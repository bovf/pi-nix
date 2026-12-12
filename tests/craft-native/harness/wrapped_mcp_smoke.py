import hashlib,json,struct,subprocess,sys,wave
from pathlib import Path
from mcp_client import MCP
P=json.loads(Path('/harness/paths.json').read_text());name=sys.argv[1]
args={'pdfcraft':['--root','/fixture'],'vectorcraft':['--headless','--automation-read-root','/fixture','--automation-write-root','/fixture']}.get(name,[])
def data(result):
 blocks=[c['text'] for c in result['content'] if c['type']=='text']
 try:return json.loads('\n'.join(blocks))
 except ValueError:return '\n'.join(blocks)
def start(label, read_roots, write_root):
 config=Path('/fixture')/(label+'.json')
 config.write_text(json.dumps({'application':name,'command':P[name]+'/bin/'+name+'-cli',
                               'readRoots':read_roots,'writeRoot':str(write_root)}))
 return MCP([P['badwater-craft-mcp']+'/bin/badwater-craft-mcp',str(config)],label)
def assert_figcraft_scope(root, reads):
 prefix='file access confined to '
 audit=(root/'startup.log').read_text().splitlines()
 scope, = [json.loads(line[len(prefix):]) for line in audit if line.startswith(prefix)]
 assert scope=={'allowedServers':[], 'read':reads, 'write':[str(root)]}
Path('/fixture/raw').mkdir(); Path('/fixture/derived').mkdir()
m=start('wrapped-'+name,['/fixture/raw'],'/fixture/derived')
assert m.call('tools/list',{})['tools']
try:
 if name=='cadcraft':
  m.tool('new_drawing',{'metric':True});v=data(m.tool('inspect_drawing',{}));assert v
 elif name=='deckcraft':
  m.tool('new_presentation',{});m.tool('add_text_box',{'x':10,'y':20,'w':300,'text':'Badwater native deck'});v=data(m.tool('inspect_slide',{}));assert 'Badwater native deck' in json.dumps(v)
 elif name=='designcraft':
  m.tool('new_document',{'title':'Badwater native design','pages':2});v=data(m.tool('inspect_document',{}));assert 'Badwater native design' in json.dumps(v)
 elif name=='effectcraft':
  cmds=data(m.tool('command_list',{}));Path('/fixture/commands.json').write_text(json.dumps(cmds,indent=2)+'\n');m.tool('command_run',{'id':'comp.new','params':{'name':'Badwater native effects','width':64,'height':64,'duration':1}});v=data(m.tool('get_project',{}));assert 'Badwater native effects' in json.dumps(v)
 elif name=='figcraft':
  root=Path('/fixture/derived/figcraft')
  original=root/'sample.figcraft'
  image=root/'sample.png'
  ident=data(m.tool('create_node',{'type':'rectangle','x':0,'y':0,'width':72,'height':48,'name':'Badwater FigCraft fixture','props':{'fill':'#3970A3'}}))['id']
  m.tool('set_properties',{'ids':[ident],'props':{'width':80}})
  assert data(m.tool('get_node',{'id':ident}))['width']==80
  m.tool('save_file',{'path':str(original)})
  m.tool('export',{'ids':[ident],'format':'png','scale':1,'path':str(image)})
  png=image.read_bytes()
  assert png[:8]==b'\x89PNG\r\n\x1a\n' and struct.unpack('>II',png[16:24])==(80,48)
  raw=Path('/fixture/raw/readable.figcraft');sibling=root.parent/'sibling.figcraft';home=Path('/fixture/home/private.figcraft')
  source=original.read_bytes()
  for path in (raw,sibling,home):path.write_bytes(source)
  escaped=root/'link.figcraft';escaped.symlink_to(sibling)
  for tool,path in [('open_file',sibling),('open_file',home),('open_file',escaped),('save_file',escaped),('save_file',raw)]:
   rejected=m.call('tools/call',{'name':tool,'arguments':{'path':str(path)}})
   assert rejected.get('isError') and 'automation path rejected' in json.dumps(rejected),(tool,path)
  assert data(m.tool('open_file',{'path':str(raw)})).get('opened')
  assert all(p.read_bytes()==source for p in (original,raw,sibling,home))
  v=data(m.tool('inspect_document',{'outline':True}));assert 'Badwater FigCraft fixture' in json.dumps(v)
 elif name=='filmcraft':
  m.tool('command_run',{'id':'file.newProject','params':{'name':'Badwater native film'}});m.tool('command_run',{'id':'file.newSequence','params':{'name':'Badwater MCP sequence','width':64,'height':64,'fps':12}});v=data(m.tool('sequence_inspect',{}));assert 'Badwater MCP sequence' in json.dumps(v)
 elif name=='gridcraft':
  m.tool('new_workbook',{});m.tool('set_cell',{'cell':'A1','input':'21'});m.tool('set_cell',{'cell':'B1','input':'=A1*2'});v=data(m.tool('get_cell',{'cell':'B1'}));assert '42' in json.dumps(v)
 elif name=='lightcraft':
  subprocess.run([P['ffmpeg']+'/bin/ffmpeg','-nostdin','-v','error','-f','lavfi','-i','color=c=orange:s=64x64','-frames:v','1','/fixture/raw/photo.png'],check=True);original=hashlib.sha256(Path('/fixture/raw/photo.png').read_bytes()).hexdigest();m.tool('import',{'paths':['/fixture/raw/photo.png'],'mode':'add'});v=data(m.tool('cmd_catalog_stats',{}));assert v;assert original==hashlib.sha256(Path('/fixture/raw/photo.png').read_bytes()).hexdigest()
 elif name=='pdfcraft':
  c=data(m.tool('doc_create',{'from':'blank','pages':2,'name':'Badwater native PDF'}));Path('/fixture/create.json').write_text(json.dumps(c,indent=2)+'\n');v=data(m.tool('doc_inspect',{}));assert 'Badwater native PDF' in json.dumps(v)
 elif name=='photocraft':
  m.tool('doc_new',{'width':64,'height':48,'name':'Badwater native image','background':'#ff0000'});v=data(m.tool('doc_inspect',{}));assert 'Badwater native image' in json.dumps(v)
 elif name=='soundcraft':
  subprocess.run([P['ffmpeg']+'/bin/ffmpeg','-nostdin','-v','error','-f','lavfi','-i','sine=frequency=330:sample_rate=48000:duration=2','-c:a','pcm_s16le','/fixture/raw/mic.wav'],check=True);original=hashlib.sha256(Path('/fixture/raw/mic.wav').read_bytes()).hexdigest();m.tool('new_session',{'name':'Badwater sound processing'});imp=data(m.tool('import_audio',{'path':'/fixture/raw/mic.wav'}));Path('/fixture/import.json').write_text(json.dumps(imp,indent=2)+'\n');m.tool('execute',{'command':'clip.gain','params':{'clips':[imp['imported'][0]['clip']],'db':-6}});m.tool('save_session',{'path':'/fixture/derived/soundcraft/processed.scraft'});v=data(m.tool('bounce_mix',{'path':'/fixture/derived/soundcraft/processed.wav','start':{'seconds':0},'end':{'seconds':2},'bit_depth':'16','normalize':False}));m.tool('open_session',{'path':'/fixture/derived/soundcraft/processed.scraft'});assert original==hashlib.sha256(Path('/fixture/raw/mic.wav').read_bytes()).hexdigest();assert Path('/fixture/derived/soundcraft/processed.wav').stat().st_size>10000
 elif name=='vectorcraft':
  m.tool('draw_shape',{'shape':'rectangle','x':10,'y':20,'width':30,'height':40,'fill':'#ff0000'});v=data(m.tool('inspect_document',{}));assert v
 elif name=='wordcraft':
  raw=Path('/fixture/raw/readable.txt');raw.write_text('Read from the dedicated input')
  original=raw.read_bytes()
  m.tool('open_document',{'path':str(raw)})
  assert 'Read from the dedicated input' in json.dumps(data(m.tool('get_text',{})))
  m.tool('new_document',{'template':'blank'});m.tool('type_text',{'text':'Badwater native words'});v=data(m.tool('get_text',{}));assert 'Badwater native words' in json.dumps(v)
  dest=Path('/fixture/derived/wordcraft/sample.docx')
  m.tool('save_document',{'path':str(dest)});assert dest.read_bytes().startswith(b'PK')
  sibling=dest.parent.parent/'sibling.docx'
  # The just-saved file is already open in memory. Probe a new file to require disk access.
  unopened=dest.with_name('unopened.docx');unopened.write_bytes(dest.read_bytes())
  rejected=m.call('tools/call',{'name':'open_document','arguments':{'path':str(unopened)}})
  assert rejected.get('isError') and 'outside the read root' in json.dumps(rejected),rejected
  for forbidden in (sibling,raw.parent/'cannot-write.docx'):
   rejected=m.call('tools/call',{'name':'save_document','arguments':{'path':str(forbidden)}})
   assert rejected.get('isError') and 'outside the write root' in json.dumps(rejected)
   assert not forbidden.exists()
  assert raw.read_bytes()==original
 else:raise ValueError(name)
 Path('/fixture/result.json').write_text(json.dumps({'application':name,'nativeMcpInitializeListMeaningfulOperation':True,'result':v},indent=2)+'\n')
finally:m.close()
if name=='figcraft':
 assert_figcraft_scope(root,['/fixture/raw',str(root)])
 # Heavy grants no extra input folders. The app folder must still open and save.
 default_root=Path('/fixture/default-derived/figcraft')
 default_root.mkdir(parents=True)
 local=default_root/'local.figcraft'
 local.write_bytes(source)
 m=start('wrapped-figcraft-default',[],default_root.parent)
 try:
  assert m.call('tools/list',{})['tools']
  assert data(m.tool('open_file',{'path':str(local)})).get('opened')
  saved=default_root/'saved.figcraft'
  m.tool('save_file',{'path':str(saved)})
  assert saved.is_file()
  for tool,path in [('open_file',raw),('save_file',sibling)]:
   rejected=m.call('tools/call',{'name':tool,'arguments':{'path':str(path)}})
   assert rejected.get('isError') and 'automation path rejected' in json.dumps(rejected),(tool,path)
 finally:m.close()
 # FigCraft appends the write root to its audit; both entries refer to the same folder.
 assert_figcraft_scope(default_root,[str(default_root)] * 2)
 print('PASS FigCraft with no extra read roots')
elif name=='wordcraft':
 root=Path('/fixture/derived/wordcraft')
 assert (root/'startup.log').read_text().splitlines()==[
  f'wordcraft-cli: files confined: read root /fixture/raw, write root {root}']
print('PASS',name,'real native MCP operation')
