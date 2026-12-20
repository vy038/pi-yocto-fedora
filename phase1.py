from qemu_vm import VM
import time
t=time.time(); v=VM(reset=True)
v.login(); print(f"booted to login in {time.time()-t:.0f}s")
print("cmdline:", v.run("cat /proc/cmdline"))
print("lsblk:", v.run("ls /dev/vd*"))
print("mount bundles:", v.run("mkdir -p /mnt/b && mount -o ro /dev/vdb /mnt/b && ls /mnt/b"))
print(v.run("rauc status 2>&1"))
print(v.run("fw_printenv BOOT_ORDER BOOT_A_LEFT BOOT_B_LEFT 2>&1"))
v.close()
