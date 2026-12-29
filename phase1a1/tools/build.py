"""Build the release place with a native edit-mode preview. Requires Luau and Rojo."""
from pathlib import Path
import subprocess
import tempfile
import json

ROOT = Path(__file__).resolve().parents[2]
TOOLS = Path(__file__).resolve().parent

def numbers(csv):
    return [float(v) for v in csv.split(',')]

def build():
    with tempfile.TemporaryDirectory(dir=TOOLS) as temp:
        # Luau module paths in the preview are relative to tools.
        folder = Path(temp)
        cli = folder / 'layout.luau'
        src = (TOOLS/'preview.luau').read_text(encoding='utf8')
        src = src.replace('../shared/Sim','../../shared/Sim')
        cli.write_text(src.replace('-- ART_SOURCE', (ROOT/'phase1a1/client/Art.lua').read_text(encoding='utf8')), encoding='utf8')
        output = subprocess.check_output(['luau', str(cli)], cwd=ROOT, text=True)
        planets = {}
        for line in output.splitlines():
            world,cls,name,shape,material,size,frame,color = line.split()
            node = planets.setdefault(world, dict(Name=world,ClassName='Model',Children=[]))
            props = dict(Anchored=True, CanCollide=False, Size=numbers(size), CFrame=numbers(frame),
                         Color=[v/255 for v in numbers(color)], Material=material)
            if cls=='Part':
                if shape!='-': props['Shape']=shape
                props.update(TopSurface='Smooth',BottomSurface='Smooth')
            node['Children'].append(dict(Name=name,ClassName=cls,Properties=props))
        assert len(planets)==2 and all(len(node['Children'])>500 for node in planets.values())
        model=folder/'EditorPreview.model.json'
        model.write_text(json.dumps(dict(ClassName='Model',Children=list(planets.values()))))
        config=json.loads((ROOT/'phase1a1.project.json').read_text())
        scene=config['tree']['Workspace']
        scene['EditorPreview']={'$path':model.name}
        scene['Camera']={'$className':'Camera','$properties':{'CFrame':[0,0,3700,1,0,0,0,1,0,0,0,1],
                                                             'Focus':[0,0,0,1,0,0,0,1,0,0,0,1]}}
        def rebase(node):
            if isinstance(node,dict):
                if '$path' in node and node['$path']!=model.name:
                    node['$path']='../../../'+node['$path']
                for v in node.values():
                    rebase(v)
        rebase(config)
        proj=folder/'release.project.json'
        proj.write_text(json.dumps(config))
        dest=ROOT/'builds/INCURSION-v0.1.1.rbxl'
        dest.parent.mkdir(exist_ok=True)
        subprocess.run(['rojo','build',str(proj),'-o',str(dest)],check=True,cwd=ROOT)
        print('Preview parts', {k:len(v['Children']) for k,v in planets.items()})

if __name__=='__main__':
    build()
