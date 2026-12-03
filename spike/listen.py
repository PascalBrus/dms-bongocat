# Reads socket2, prints only bongocat events with input->receipt latency (ms).
import os, socket, time, sys
p = f"{os.environ['XDG_RUNTIME_DIR']}/hypr/{os.environ['HYPRLAND_INSTANCE_SIGNATURE']}/.socket2.sock"
s = socket.socket(socket.AF_UNIX); s.connect(p); buf = b""
while True:
    buf += s.recv(4096)
    *lines, buf = buf.split(b"\n")
    for l in lines:
        if l.startswith(b"custom>>bongocat,"):
            now = time.clock_gettime(time.CLOCK_MONOTONIC) * 1000
            _, cat, st, t = l.decode().split(",")
            print(f"{time.time():.3f} {cat:9} state={st} lat={now - int(t):.2f}ms", flush=True)
