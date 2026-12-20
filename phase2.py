from qemu_vm import VM
import time, re
B = "/mnt/b"
v = VM(reset=True); v.login(); v.run(f"mkdir -p {B} && mount -o ro /dev/vdb {B}")
def status():
    out = v.run("rauc status 2>&1"); 
    return re.sub(r"\x1b\[[0-9;]*m", "", out)
def env(): return v.run("fw_printenv BOOT_ORDER BOOT_A_LEFT BOOT_B_LEFT").replace("\n", " ")
def booted(): return re.search(r"Booted from: (.*)", status()).group(1)

print("== boot 1:", booted(), "|", env(), flush=True)

print("== 1. evil bundle (signed by untrusted CA)", flush=True)
print(v.run(f"rauc install {B}/evil-qemu.raucb 2>&1; echo rc=$?").splitlines()[-3:], flush=True)
print("   after:", env(), flush=True)

print("== 2. good update A->B", flush=True)
t=time.time(); out = v.run(f"rauc install {B}/update-bundle-qemuarm64.raucb 2>&1; echo rc=$?", timeout=600)
print(f"   install took {time.time()-t:.0f}s;", out.splitlines()[-4:], flush=True)
print("   after install:", env(), flush=True)
v.p.sendline("reboot"); t=time.time(); v.login()
print(f"   rebooted in {time.time()-t:.0f}s -> booted from", booted(), "|", env(), flush=True)
time.sleep(5); print("   after mark-good:", env(), flush=True)

print("== 3. bad bundle -> rollback", flush=True)
v.run(f"mkdir -p {B} && mount -o ro /dev/vdb {B}")
out = v.run(f"rauc install {B}/bad-bundle-qemuarm64.raucb 2>&1; echo rc=$?", timeout=600)
print("   ", out.splitlines()[-3:], "|", env(), flush=True)
v.p.sendline("reboot"); t=time.time(); panics=0; picks=[]
while True:
    i = v.p.expect(["Attempted to kill init", r"Selected rootfs slot (\w)", "login:"], timeout=300)
    if i==0: panics+=1; print(f"   panic #{panics} at +{time.time()-t:.0f}s", flush=True)
    elif i==1: picks.append(v.p.match.group(1)); print(f"   U-Boot picked slot {picks[-1]} at +{time.time()-t:.0f}s", flush=True)
    else: break
print(f"   login prompt after {time.time()-t:.0f}s total; slot picks={picks}; panics={panics}", flush=True)
v.p.sendline("root"); v.p.expect("# "); v.p.sendline("export PS1='VMP> '"); v.p.expect("VMP> "); v.p.expect("VMP> ")
print("   booted from", booted(), "|", env(), flush=True)
print(status(), flush=True)
v.close()
print("DONE", flush=True)
