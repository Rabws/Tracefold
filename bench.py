"""Linux. Build release binary first. No input from the network."""
import os, time, statistics, subprocess, tempfile, json

exe = "_build/native/release/build/cmd/cmd.exe"
with tempfile.TemporaryFile() as f, tempfile.TemporaryFile() as output:
    f.write(b'{"Package":"p","Action":"start"}\n')
    for i in range(9000):
        for action in ("run", "pass"):
            f.write(('{"Package":"p","Action":"%s","Test":"Test%05d"}\n' % (action,i)).encode())
    f.write(b'{"Package":"p","Action":"pass"}\n')
    print("input bytes", f.tell())
    f.seek(0)
    subprocess.run([exe],stdin=f,stdout=output,check=True)
    output.seek(0)
    check=json.load(output)
    assert check["status"]=="PASS" and check["passed"]==9000 and len(check["timeline"])==18002
    for flags in [[], ["--html"]]:
        times, rss = [], []
        for i in range(6):
            f.seek(0)
            start=time.perf_counter()
            p=subprocess.Popen([exe]+flags,stdin=f,stdout=subprocess.DEVNULL)
            pid, result, usage=os.wait4(p.pid,0)
            p.returncode=os.waitstatus_to_exitcode(result)
            assert p.returncode==0
            if i:
                times.append(round((time.perf_counter()-start)*1000,2))
                rss.append(usage.ru_maxrss)
        print(flags or ["json"], "ms",times,"median",statistics.median(times),"peak KiB",max(rss))
