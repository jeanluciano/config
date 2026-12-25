import argparse
import http.client
import json
import os
from pathlib import Path
import subprocess
import sys
import urllib.parse
import urllib.request


# The Nix wrapper supplies the host profile before the user's arguments.
CONFIG = json.loads(sys.argv[1])
PORT = CONFIG["port"]
BASE_URL = f"http://127.0.0.1:{PORT}"
SERVICE = "llama-swap.service"


def http_json(url, method="GET", timeout=3.0):
    req = urllib.request.Request(url, method=method)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        body = resp.read().strip()
        if method == "GET":
            return json.loads(body)


def running_models():
    try:
        data = http_json(f"{BASE_URL}/running")
        rows = data.get("running") if isinstance(data, dict) else data
        if isinstance(rows, list):
            return rows
    except (OSError, http.client.HTTPException, ValueError):
        pass
    return []


def any_model_busy(running):
    for item in running:
        if not isinstance(item, dict) or item.get("state") != "ready":
            return True
        model_id = item.get("model")
        if not isinstance(model_id, str) or not model_id:
            return True
        encoded = urllib.parse.quote(model_id, safe="")
        try:
            status = http_json(f"{BASE_URL}/upstream/{encoded}/v1/status", timeout=2.0)
            if (
                status["service"] != "basalt"
                or status["loaded"] is not True
                or status["loading"] is not False
            ):
                return True
            queue = status["concurrency"]
            counts = (status["activity"]["in_flight"], queue["running"], queue["queued"], queue["preempted"])
            if any(type(count) is not int or count != 0 for count in counts):
                return True
        except (OSError, http.client.HTTPException, KeyError, TypeError, ValueError):
            # Never interrupt a request unless the server is known to be idle.
            return True
    return False


def gpu_status_line():
    # Don't wake the ThinkPad's suspended discrete GPU just to report its state.
    if CONFIG["profile"] == "thinkpad-8gb-96gb":
        pci_status = Path("/sys/bus/pci/devices/0000:01:00.0/power/runtime_status")
        try:
            if pci_status.read_text().strip() == "suspended":
                return "D3cold suspended (0 MiB VRAM, sleeping)"
        except OSError:
            pass
    try:
        return subprocess.check_output(
            ["nvidia-smi", "--query-gpu=name,memory.used,memory.total,power.draw", "--format=csv,noheader"],
            text=True, stderr=subprocess.DEVNULL, timeout=3,
        ).strip() or "NVIDIA GPU active"
    except (OSError, subprocess.SubprocessError):
        return "unavailable"


def cmd_status():
    svc = subprocess.run(
        ["systemctl", "--user", "is-active", SERVICE], text=True, capture_output=True,
    ).stdout.strip() or "inactive"
    names = [r.get("model") if isinstance(r, dict) else str(r) for r in running_models()]
    print(f"Profile:   {CONFIG['profile']}")
    print(f"Service:   {SERVICE} ({svc})")
    print(f"Endpoint:  http://{CONFIG['host']}:{PORT}  (UI: {BASE_URL}/ui)")
    print(f"ModelsDir: {CONFIG['modelsDir']}")
    print(f"Loaded:    {', '.join(names) if names else 'none (0 MB VRAM)'}")
    print(f"GPU:       {gpu_status_line()}")


def cmd_unload(args):
    running = running_models()
    if not running:
        if not args.quiet:
            print("No models currently loaded.")
        return
    if args.if_idle and any_model_busy(running):
        if not args.quiet:
            print("Could not confirm idle state — skipping unload (--if-idle).")
        return
    try:
        http_json(f"{BASE_URL}/api/models/unload", method="POST", timeout=15.0)
        if not args.quiet:
            print("Unloaded all models (VRAM & RAM freed).")
    except (OSError, http.client.HTTPException) as exc:
        if not args.quiet:
            print(f"Failed to contact llama-swap at {BASE_URL}: {exc}", file=sys.stderr)
        sys.exit(1)


def cmd_service(action):
    if action == "stop":
        try:
            http_json(f"{BASE_URL}/api/models/unload", method="POST", timeout=10.0)
        except (OSError, http.client.HTTPException):
            pass
    subprocess.run(["systemctl", "--user", action, SERVICE], check=True)
    print(f"{SERVICE}: {action} OK")


def cmd_remote(args):
    base = f"http://{args.host}:{args.port}/v1"
    try:
        items = http_json(f"{base}/models", timeout=4.0)["data"]
        print(f"Remote OK: {base} ({len(items)} models)")
        for item in items:
            print(f"  - {item['id']}")
    except (OSError, http.client.HTTPException, ValueError, TypeError, KeyError) as exc:
        sys.exit(f"Could not reach {base}/models: {exc}")


def cmd_tunnel(args):
    local = f"127.0.0.1:{args.local_port}"
    target = f"127.0.0.1:{PORT}"
    if args.reverse:
        print(f"Pushing local {target} -> {args.host}:{local} (Ctrl+C to close tunnel)...", flush=True)
    else:
        print(f"Forwarding {args.host}:{target} -> local http://{local}/v1 (Ctrl+C to close tunnel)...", flush=True)
    os.execlp(
        "ssh", "ssh", "-N", "-o", "ExitOnForwardFailure=yes", "-o", "ServerAliveInterval=30",
        "-R" if args.reverse else "-L", f"{local}:{target}", args.host,
    )


def cmd_logs(args):
    if not args.upstream:
        os.execlp("journalctl", "journalctl", "--user", "-u", SERVICE, "-f")
    try:
        with urllib.request.urlopen(f"{BASE_URL}/logs/stream/upstream") as resp:
            for raw in resp:
                sys.stdout.write(raw.decode("utf-8", errors="replace"))
                sys.stdout.flush()
    except KeyboardInterrupt:
        return
    except (OSError, http.client.HTTPException) as exc:
        sys.exit(f"Could not stream upstream logs from {BASE_URL}: {exc}")


def main():
    parser = argparse.ArgumentParser(prog="llm", description="Manage local Basalt + llama-swap inference")
    sub = parser.add_subparsers(dest="cmd", required=True)
    sub.add_parser("status", help="Show profile, service status, loaded models, and GPU state")
    unload = sub.add_parser("unload", help="Unload all loaded models to free VRAM and RAM")
    unload.add_argument("--if-idle", action="store_true", help="Only unload if every model is idle")
    unload.add_argument("--quiet", "-q", action="store_true", help="Suppress normal output")
    sub.add_parser("reload", help="Check packs and apply the built llama-swap config")
    sub.add_parser("start", help="Start llama-swap user service")
    sub.add_parser("stop", help="Unload models and stop llama-swap")
    sub.add_parser("restart", help="Restart llama-swap user service")
    sub.add_parser("models", help="List configured Basalt models")
    remote = sub.add_parser("remote", help="Check connectivity and models on the other machine")
    remote.add_argument("host", help="Remote hostname or IP (e.g. desktop)")
    remote.add_argument("port", nargs="?", type=int, default=PORT)
    tunnel = sub.add_parser("tunnel", help="Open encrypted SSH tunnel for cross-machine inference")
    tunnel.add_argument("--reverse", "-R", action="store_true", help="Push this machine's server to the remote host")
    tunnel.add_argument("host", help="SSH host (e.g. desktop)")
    tunnel.add_argument("local_port", nargs="?", type=int, default=8081)
    logs = sub.add_parser("logs", help="Follow llama-swap or upstream Basalt logs")
    logs.add_argument("--upstream", "-u", action="store_true", help="Stream raw Basalt logs from llama-swap")

    args = parser.parse_args(sys.argv[2:])
    if args.cmd == "status":
        cmd_status()
    elif args.cmd == "unload":
        cmd_unload(args)
    elif args.cmd == "reload":
        subprocess.run([CONFIG["prepare"]], check=True)
        print("Applied llama-swap configuration.")
    elif args.cmd in ("start", "stop", "restart"):
        cmd_service(args.cmd)
    elif args.cmd == "models":
        print(f"Configured models ({len(CONFIG['models'])}):")
        for name in CONFIG["models"]:
            print(f"  - {name}")
    elif args.cmd == "remote":
        cmd_remote(args)
    elif args.cmd == "tunnel":
        cmd_tunnel(args)
    elif args.cmd == "logs":
        cmd_logs(args)


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as exc:
        sys.exit(exc.returncode)
