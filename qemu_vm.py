"""Tiny pexpect wrapper around the qemuarm64 RAUC demo VM. Usage: import and call VM()."""
import pexpect, shutil, sys, time
Q = "/mnt/yocto/work/artifacts/qemu"
class VM:
    def __init__(self, reset=False, log="/mnt/yocto/work/qemu-serial.log"):
        if reset:
            shutil.copy(f"{Q}/disk.pristine.qcow2", f"{Q}/disk.qcow2")
            shutil.copy(f"{Q}/bootenv.pristine.img", f"{Q}/bootenv.img")
        self.logf = open(log, "a")
        self.p = pexpect.spawn("qemu-system-aarch64", [
            "-machine", "virt", "-cpu", "cortex-a57", "-smp", "2", "-m", "1G", "-nographic", "-bios", f"{Q}/u-boot.bin",
            "-drive", f"id=disk0,file={Q}/disk.qcow2,if=none,format=qcow2", "-device", "virtio-blk-device,drive=disk0",
            "-drive", f"id=disk1,file={Q}/bundles.img,if=none,format=raw,readonly=on", "-device", "virtio-blk-pci,drive=disk1",
            "-drive", f"if=pflash,format=raw,index=1,file={Q}/bootenv.img",
        ], encoding="utf-8", timeout=400, codec_errors="replace")
        self.p.logfile_read = self.logf
    def login(self):
        self.p.expect("login:"); self.p.sendline("root")
        self.p.expect(r"# ")
        self.p.sendline("export PS1='VMP> '"); self.p.expect("VMP> "); self.p.expect("VMP> ")
    def run(self, cmd, timeout=300):
        self.p.sendline(cmd); self.p.expect("VMP> ", timeout=timeout)
        return self.p.before.split("\n", 1)[-1].replace("\r", "").strip()
    def close(self):
        self.p.terminate(force=True)
