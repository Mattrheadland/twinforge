"""Copies the crowd sounds (made by tools/sfx_craft.py) into public/sfx/ as level-matched mp3s.
  python tools/sfx_collect.py <crafted dir> public/sfx
Every other sound effect is designed by tools/sfx_design.py, which writes straight to public/sfx/.
Sources and licences are in docs/ASSET_RIGHTS.md. Peaks are set to -1 dB so nothing clips.
"""
import os, subprocess, sys

crafted, out = sys.argv[1:3]
os.makedirs(out, exist_ok=True)
for name in ('cheer', 'ooh'):
    src = os.path.join(crafted, name + '.mp3')
    # measure the peak, then lift or lower it to -1 dB
    probe = subprocess.run(['ffmpeg', '-hide_banner', '-i', src, '-af', 'volumedetect', '-f', 'null', '-'], capture_output=True, text=True).stderr
    peak = float(probe.split('max_volume:')[1].split('dB')[0])
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', src, '-af', f'volume={-1 - peak:.2f}dB',
                    '-ac', '2', '-ar', '44100', '-b:a', '96k', os.path.join(out, name + '.mp3')], check=True)
    print(name, f'{os.path.getsize(os.path.join(out, name + ".mp3")) // 1024} KB')
