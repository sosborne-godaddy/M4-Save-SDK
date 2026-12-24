"""Local emulator tests. All cards and modified builds are temporary."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import argparse, os, subprocess, tempfile, shutil, binascii
root=Path(__file__).resolve().parent
rom=(root/'UNIVERSAL.cpr').read_bytes()
def run(mode,initial=None,image=rom,frames=410):
    with tempfile.TemporaryDirectory() as td:
        w=Path(td)
        shutil.copytree(exe.parent/'roms',w/'roms')
        sd=w/'sd'
        (sd/'saves').mkdir(parents=True)
        cart=sd/'UNIVERSAL.cpr'
        cart.write_bytes(image)
        sav=sd/'saves/UNIVERSAL.SAV'
        if initial is not None:sav.write_bytes(initial)
        if mode=='pico':args=['--picogx','sd','--picogx-launch',cart.name]
        elif mode=='plain':args=['--cart',str(cart)]
        else:
            shutil.copyfile(runner,w/'run.rom')
            shutil.copyfile(navigator,w/'nav.rom')
            args=['--m4','sd','--xrom','4=run.rom','--xrom','5=nav.rom','--f1first']
            args+=['--type',r'|NAV\n','--keys','r180,ArrowDown,r30,Enter,r420'] if mode=='nav' else ['--type',r'|M4RUN,"UNIVERSAL.cpr"\n']
        p=subprocess.run([exe,'--model','cpc6128plus',*args,'--frames',str(frames),'--shot','shot.bmp','--dumpram','ram.bin'],cwd=w,env=dict(os.environ,CPCSE_HOME=str(w)),capture_output=True,timeout=130,creationflags=getattr(subprocess,'CREATE_NO_WINDOW',0))
        assert p.returncode==0,(p.stdout[-300:],p.stderr[-300:])
        mem=(w/'ram.bin').read_bytes()
        data=sav.read_bytes() if sav.exists() else b''
        print(mode,hex(mem[0x8102]),mem[0x4000:0x400b].hex(),len(data),data[:11].hex(),flush=True)
        return mem[0x8102],data

def record(n,size=367):
    header=b'UD01'+bytes([1])+size.to_bytes(2,'little')
    payload=bytearray(size)
    payload[0]=payload[-1]=n
    return header+binascii.crc_hqx(header+payload,65535).to_bytes(2,'little')+payload+bytes(16375-size)

def cycle(order):
    data=None
    for mode,n,col in zip(order,[1,2,2],[0x4b,0x53,0x52]):
        color,data=run(mode,data)
        assert color==col and data==record(n),mode

def variant(size):
    with tempfile.TemporaryDirectory() as td:
        w=Path(td)
        for p in root.glob('*.asm'):shutil.copyfile(p,w/p.name)
        src=w/'universal.asm'
        src.write_text(src.read_text().replace('saveSize equ 367',f'saveSize equ {size}'))
        subprocess.run(['rasm',src.name,'-oc','test.cpr'],cwd=w,check=True,stdout=subprocess.DEVNULL)
        return (w/'test.cpr').read_bytes()

def boundary(pair):
    mode,size=pair
    col,data=run(mode,None,variant(size),frames=620 if size>1000 else 350)
    assert col==0x4b and data==record(1,size),(mode,size)
    if size==16374:
        col,nextdata=run('pico' if mode=='run' else 'run',data,variant(size),frames=900)
        assert col==0x53 and nextdata==record(2,size)

def damaged(pair):
    mode,offset=pair
    initial=bytearray(record(1))
    initial[offset]^=1
    col,data=run(mode,initial)
    assert col==0x4c and data==initial,(mode,offset)

def extra():
    assert run('plain',frames=150)==(0x55,b'')
    with ThreadPoolExecutor(3) as pool:
        list(pool.map(boundary,[('run',1),('run',119),('run',120),('pico',16374),('run',16374)]))
        list(pool.map(damaged,[('pico',0),('pico',4),('run',5),('pico',7),('run',375)]))
    print('Edge and refusal tests passed')

if __name__=='__main__':
    if not __debug__:
        raise SystemExit("Run without -O to enable checks.")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('emulator', type=Path)
    parser.add_argument('navigator_rom', type=Path)
    parser.add_argument('m4run_rom', type=Path)
    args = parser.parse_args()
    exe = args.emulator.resolve(strict=True)
    navigator = args.navigator_rom.resolve(strict=True)
    runner = args.m4run_rom.resolve(strict=True)
    assert variant(367) == rom, "Rebuilt cartridge differs from UNIVERSAL.cpr"

    with ThreadPoolExecutor(2) as pool:
        list(pool.map(cycle,[('pico','nav','pico'),('run','pico','run')]))

    extra()
