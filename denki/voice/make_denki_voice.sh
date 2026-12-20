#!/bin/bash
# 電気の基礎クイズの声のファイル(denki_voice.json)を、MacのVOICEPEAKで一括して作る
# 使い方: このファイルと denki_voice_texts.tsv を ~/VOICEPEAK一括/denki に置き、ターミナルで
#   cd ~/VOICEPEAK一括/denki && bash make_denki_voice.sh
# 途中で止めても、もう一度同じ1行を実行すれば、できていない分だけ続きから作ります。
# できた denki_voice.json を iPhone に送り(AirDropなど)、クイズの「声のファイルを読み込む」で選びます。

cd "$(dirname "$0")" || exit 1
VP="${VP:-/Applications/voicepeak.app/Contents/MacOS/voicepeak}"
TEXTS="denki_voice_texts.tsv"
OUT="denki_voice.json"
WORK="clips"
SPEED="${SPEED:-110}"        # 読む速さ。クイズは少しゆっくりめ
LIMIT="${LIMIT:-60}"                     # 1本あたりの打ち切り秒数
TRIES=3                      # やり直しの回数
NARRATOR="${NARRATOR:-}"     # 空ならランダムに1人選ぶ(一度決めた人を voice_narrator.txt に残す)

[ -x "$VP" ] || { echo "VOICEPEAKが見つかりません: $VP"; exit 1; }
[ -f "$TEXTS" ] || { echo "$TEXTS がありません。このフォルダに置いてください。"; exit 1; }
mkdir -p "$WORK"

# 固まって残っているVOICEPEAKを先に終わらせる
pkill -9 -f "voicepeak.app/Contents/MacOS/voicepeak" 2>/dev/null

# ナレーター: 前回と同じ人で続ける。初回はランダム
if [ -z "$NARRATOR" ] && [ -f voice_narrator.txt ]; then NARRATOR="$(cat voice_narrator.txt)"; fi
if [ -z "$NARRATOR" ]; then
  NARRATOR="$("$VP" --list-narrator 2>/dev/null </dev/null | grep -v '^\s*$' | awk 'BEGIN{srand()}{a[NR]=$0}END{if(NR)print a[int(rand()*NR)+1]}')"
  [ -n "$NARRATOR" ] && echo "$NARRATOR" > voice_narrator.txt
fi
echo "ナレーター: ${NARRATOR:-(VOICEPEAKの標準)}  速さ: $SPEED"

run_vp() { # $1=文 $2=書き出し先wav
  local args=(-s "$1" --speed "$SPEED" -o "$2")
  [ -n "$NARRATOR" ] && args+=(-n "$NARRATOR")
  "$VP" "${args[@]}" </dev/null >/dev/null 2>&1 &
  local pid=$! s=0
  while kill -0 "$pid" 2>/dev/null; do
    sleep 1; s=$((s+1))
    if [ "$s" -ge "$LIMIT" ]; then
      kill -9 "$pid" 2>/dev/null; pkill -9 -f "voicepeak.app/Contents/MacOS/voicepeak" 2>/dev/null
      return 1
    fi
  done
  wait "$pid"; [ -s "$2" ]
}

total=$(grep -c . "$TEXTS"); n=0; made=0; fail=0; start=$(date +%s)
while IFS=$'\t' read -r id text <&3; do
  [ -z "$id" ] && continue
  n=$((n+1))
  m4a="$WORK/$id.m4a"
  [ -s "$m4a" ] && continue
  wav="$WORK/$id.wav"; ok=0
  for t in $(seq 1 "$TRIES"); do
    rm -f "$wav"
    if run_vp "$text" "$wav"; then ok=1; break; fi
    echo "  やり直し($t): $id"
  done
  if [ "$ok" = 1 ] && afconvert -f m4af -d aac -b 48000 "$wav" "$m4a" 2>/dev/null; then
    rm -f "$wav"; made=$((made+1)); echo "[$n/$total] $id"
  else
    rm -f "$wav" "$m4a"; fail=$((fail+1)); echo "[$n/$total] $id  作れませんでした"
  fi
done 3< "$TEXTS"

# iPhoneに読み込ませる1つのファイルにまとめる
{
  printf '{"set":"denki","clips":{'
  first=1
  while IFS=$'\t' read -r id text; do
    [ -s "$WORK/$id.m4a" ] || continue
    [ "$first" = 1 ] || printf ','
    first=0
    printf '"%s":"' "$id"; base64 -i "$WORK/$id.m4a" | tr -d '\n'; printf '"'
  done < "$TEXTS"
  printf '}}'
} > "$OUT"

have=$(ls "$WORK"/*.m4a 2>/dev/null | wc -l | tr -d ' ')
echo ""
echo "今回作った数: $made  作れなかった数: $fail  かかった時間: $(( ($(date +%s)-start)/60 ))分"
echo "声のファイル: $(pwd)/$OUT  (全${total}本のうち ${have}本入り)"
if [ "$fail" -gt 0 ]; then echo "作れなかった分は、もう一度同じコマンドを実行すると続きから作ります。"; fi
exit 0
