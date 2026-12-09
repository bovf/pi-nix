#!/usr/bin/env python3
"""Reproduce installed native gates without host files/network/display/provider access.
Arguments are Nix-evaluated paths/runtime JSON receipts; no media is accepted from the host.
"""
import argparse,json,os,shutil,subprocess,tempfile,time
from pathlib import Path

parser=argparse.ArgumentParser();parser.add_argument('--paths',type=Path,required=True);parser.add_argument('--output',type=Path);args=parser.parse_args();paths=json.loads(args.paths.read_text())
apps=['cadcraft','deckcraft','designcraft','effectcraft','figcraft','filmcraft','gridcraft','lightcraft','pdfcraft','photocraft','soundcraft','vectorcraft','wordcraft']
for key in ['bubblewrap','bash','coreutils','python3','ffmpeg','git','badwater-craft-mcp','craft-defaults',*apps]:
 value=paths[key];assert value.startswith('/nix/store/') and Path(value).exists(),key
output=(args.output or Path(tempfile.mkdtemp(prefix='badwater-craft-acceptance-'))).absolute();assert str(output).startswith('/tmp/') and output.resolve()==output and not output.is_symlink();output.mkdir(mode=0o700,exist_ok=True);assert not list(output.iterdir())
harness=output/'harness';shutil.copytree(Path(__file__).parent/'harness',harness,copy_function=shutil.copyfile);(harness/'paths.json').write_text(json.dumps(paths));results=[]
cases=[('companion-confinement','craft_security_gate.py')]+[(name,'wrapped_mcp_smoke.py') for name in apps]
for name,script in cases:
 fixture=output/name;fixture.mkdir(mode=0o700)
 for child in ['home','config','data','cache','runtime','tmp']:(fixture/child).mkdir(mode=0o700)
 command=[paths['bubblewrap']+'/bin/bwrap','--unshare-all','--die-with-parent','--new-session','--ro-bind','/nix/store','/nix/store','--proc','/proc','--dev','/dev','--tmpfs','/tmp','--dir','/bin','--ro-bind',paths['bash']+'/bin/bash','/bin/sh','--dir','/usr','--dir','/usr/bin','--ro-bind',paths['coreutils']+'/bin/env','/usr/bin/env','--bind',str(fixture),'/fixture','--ro-bind',str(harness),'/harness','--chdir','/fixture','--clearenv']
 for key,value in {'HOME':'/fixture/home','XDG_CONFIG_HOME':'/fixture/config','XDG_DATA_HOME':'/fixture/data','XDG_CACHE_HOME':'/fixture/cache','XDG_RUNTIME_DIR':'/fixture/runtime','TMPDIR':'/fixture/tmp','PATH':':'.join(paths[n]+'/bin' for n in ['python3','ffmpeg','bash','coreutils','git']),'PI_OFFLINE':'1','GIT_CONFIG_NOSYSTEM':'1','PYTHONDONTWRITEBYTECODE':'1','RAYON_NUM_THREADS':'3','OMP_NUM_THREADS':'3'}.items():command+=['--setenv',key,value]
 command += [paths['python3']+'/bin/python3','/harness/'+script]
 if script=='wrapped_mcp_smoke.py':command.append(name)
 (output/(name+'.command.json')).write_text(json.dumps(command));start=time.monotonic()
 with (output/(name+'.stdout')).open('wb') as out,(output/(name+'.stderr')).open('wb') as err:
  try:r=subprocess.run(command,stdout=out,stderr=err,timeout=2400);status=r.returncode
  except subprocess.TimeoutExpired:status=124
 result={'case':name,'status':status,'seconds':time.monotonic()-start,'runtime':paths['badwater-craft-mcp']};results.append(result);(output/'results.json').write_text(json.dumps(results,indent=2));print(name,status,flush=True)
 if status:raise SystemExit(status)
print('PASS installed synthetic native gates:',output)
