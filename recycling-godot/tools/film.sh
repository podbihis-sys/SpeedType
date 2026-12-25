#!/bin/bash
# Macht aus dem Intro-Video (Hochformat, 14 s, 25 Bilder/s) die Fassungen für Browser und App: tools/film.sh VIDEO.mp4
# Szene 2: dünner dunkler Rand weg. Szene 3: die Presse schlägt bei 5,02 s auf den Schlag im Lied auf (im Video erst bei 5,44 s).
set -e; IN="$(realpath "$1")"; cd "$(dirname "$0")/.."; T=$(mktemp -d); trap 'rm -r "$T"' EXIT
ffmpeg -v error -y -i "$IN" -filter_complex "[0:v]split=5[a][b][c][d][e];
[a]trim=0:2,setpts=PTS-STARTPTS[A];
[b]trim=2:4,setpts=PTS-STARTPTS,crop=702:1248,scale=720:1280:flags=lanczos,setsar=1[B];
[c]trim=4:5.44,setpts=(PTS-STARTPTS)*1.02/1.44,fps=25,trim=0:1.04,setpts=PTS-STARTPTS[C];
[d]trim=5.44:6,setpts=PTS-STARTPTS,minterpolate=fps=50:mi_mode=mci,setpts=PTS*0.96/0.54,fps=25,tpad=stop_mode=clone:stop=5,trim=end_frame=24,setpts=PTS-STARTPTS[D];
[e]trim=6:14,setpts=PTS-STARTPTS[E];
[A][B][C][D][E]concat=n=5:v=1,fps=25,trim=end_frame=350[v]" -map "[v]" -an -c:v libx264 -qp 8 -preset veryfast "$T/m.mp4"
ffmpeg -v error -y -i "$T/m.mp4" -c:v libx264 -preset slow -profile:v high -pix_fmt yuv420p -b:v 1600k -maxrate 3500k -bufsize 4000k -g 50 -movflags +faststart web/intro.mp4 &
ffmpeg -v error -y -i "$T/m.mp4" -c:v libvpx-vp9 -b:v 1500k -g 50 -deadline good -cpu-used 4 -row-mt 1 web/intro.webm &
ffmpeg -v error -y -i "$T/m.mp4" -c:v libtheora -q:v 5 -g 50 intro/intro.ogv & wait
ffmpeg -v error -y -i "$T/m.mp4" -frames:v 1 -q:v 5 web/poster.jpg; ffmpeg -v error -y -i "$T/m.mp4" -frames:v 1 -vf "scale=18:32:flags=area,scale=90:160:flags=bicubic" -q:v 80 intro/blur.webp
ls -l web/intro.mp4 web/intro.webm intro/intro.ogv web/poster.jpg intro/blur.webp; ffprobe -v error -count_frames -show_entries stream=nb_read_frames,duration -of csv web/intro.mp4
