#!/bin/bash
# Build the hero film assets from the trailer the team hands over (any H.264/AAC mp4, 16:9).
# usage: bash tools/prep_film.sh trailer.mp4 [poster-second]      (from the repository root)
# Writes public/media/film/film.mp4 (720p, about 4 Mbps), film-sd.mp4 (480p, for phones),
#        poster.webp and poster-sm.webp (the frame at poster-second, default 2.6, where the title card is up).
# Then set `film.duration` in src/content.ts to the new length (ffprobe prints it below).
set -euo pipefail
src=$1; at=${2:-2.6}; out=public/media/film
mkdir -p "$out"
ffmpeg -v error -y -i "$src" -map 0:v:0 -map 0:a:0 -c:v libx264 -preset slow -crf 20 -maxrate 4500k -bufsize 9000k \
  -profile:v high -pix_fmt yuv420p -g 60 -c:a aac -b:a 160k -movflags +faststart "$out/film.mp4"
ffmpeg -v error -y -i "$src" -map 0:v:0 -map 0:a:0 -vf scale=-2:480:flags=lanczos -c:v libx264 -preset slow -crf 23 \
  -maxrate 1600k -bufsize 3200k -profile:v high -pix_fmt yuv420p -g 60 -c:a aac -b:a 128k -movflags +faststart "$out/film-sd.mp4"
ffmpeg -v error -y -ss "$at" -i "$src" -frames:v 1 -c:v libwebp -quality 82 "$out/poster.webp"
ffmpeg -v error -y -ss "$at" -i "$src" -frames:v 1 -vf scale=854:-2:flags=lanczos -c:v libwebp -quality 78 "$out/poster-sm.webp"
ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$out/film.mp4"
