#!/bin/bash
# ClaudeDance 설치 스크립트
# 사용법: ClaudeDance.swift 와 같은 폴더에서 `bash install.sh [메시지] [--style 춤] [--position 위치] [--duration 초]`
#   옵션을 주면 답변이 끝날 때마다 그 옵션으로 춤춥니다.
#   이미 설치한 상태에서 다시 실행하면 새로 빌드하고, 훅 옵션도 이번에 준 옵션으로 바꿉니다.
#   옵션 없이 실행하면 기본값(무작위 춤, 위쪽 가운데, 10초)으로 되돌립니다.
set -euo pipefail

SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
DEST_DIR="$CLAUDE_DIR/claude-dance"
SETTINGS="$CLAUDE_DIR/settings.json"
BIN_CMD="~/.claude/claude-dance/ClaudeDance"
if [ "$CLAUDE_DIR" != "$HOME/.claude" ]; then
  BIN_CMD="\"$DEST_DIR/ClaudeDance\""
fi

STYLES="bounce wiggle spin jump windmill drive snowman dragon dragon-roar dragon-xmas"
POSITIONS="top top-left top-right bottom bottom-left bottom-right center"

usage() {
  echo "사용법: bash install.sh [메시지] [--style 춤] [--position 위치] [--duration 초]"
  echo "  --style     $STYLES (생략하면 무작위)"
  echo "  --position  $POSITIONS (생략하면 top)"
  echo "  --duration  1 ~ 60 사이의 초 (생략하면 10)"
}

# 0) 옵션 확인
validate_args() {
  local first=1
  while [ $# -gt 0 ]; do
    case "$1" in
      -h|--help)
        usage; exit 0 ;;
      --style|--position|--duration)
        if [ $# -lt 2 ]; then
          echo "❌ $1 뒤에 값이 없습니다."; usage; exit 1
        fi
        local value="$2"
        case "$1" in
          --style)
            if [[ " $STYLES " != *" $value "* ]]; then
              echo "❌ 알 수 없는 춤입니다: $value"; usage; exit 1
            fi ;;
          --position)
            if [[ " $POSITIONS " != *" $value "* ]]; then
              echo "❌ 알 수 없는 위치입니다: $value"; usage; exit 1
            fi ;;
          --duration)
            if ! [[ "$value" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
              echo "❌ 시간은 숫자로 입력해주세요: $value"; usage; exit 1
            fi ;;
        esac
        shift 2 ;;
      --*)
        echo "❌ 알 수 없는 옵션입니다: $1"; usage; exit 1 ;;
      *)
        # 말풍선 문구는 맨 앞에만 올 수 있음
        if [ $first -ne 1 ]; then
          echo "❌ 말풍선 문구는 맨 앞에 써주세요: $1"; usage; exit 1
        fi
        shift ;;
    esac
    first=0
  done
}
validate_args "$@"

# 1) 환경 확인
if [ "$(uname)" != "Darwin" ]; then
  echo "❌ macOS 에서만 동작합니다."; exit 1
fi
if ! command -v swiftc >/dev/null 2>&1; then
  echo "❌ swiftc 가 없습니다. 먼저 'xcode-select --install' 로 Command Line Tools 를 설치해주세요."; exit 1
fi
if [ ! -f "$SRC_DIR/ClaudeDance.swift" ]; then
  echo "❌ $SRC_DIR 에 ClaudeDance.swift 가 없습니다. install.sh 와 같은 폴더에 두고 실행해주세요."; exit 1
fi

# 2) 빌드
mkdir -p "$DEST_DIR"
if [ "$SRC_DIR" != "$DEST_DIR" ]; then
  cp "$SRC_DIR/ClaudeDance.swift" "$DEST_DIR/"
fi
echo "🔨 빌드 중..."
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path 2>/dev/null || true)"
if [ -n "$SDK_PATH" ]; then
  swiftc -O -sdk "$SDK_PATH" "$DEST_DIR/ClaudeDance.swift" -o "$DEST_DIR/ClaudeDance"
else
  swiftc -O "$DEST_DIR/ClaudeDance.swift" -o "$DEST_DIR/ClaudeDance"
fi
echo "✅ 빌드 완료: $DEST_DIR/ClaudeDance"

# 3) settings.json 에 Stop 훅 등록 (이미 있으면 이번 옵션으로 교체)
if [ -f "$SETTINGS" ]; then
  cp "$SETTINGS" "$SETTINGS.bak-dance"
  echo "💾 기존 설정 백업: $SETTINGS.bak-dance"
fi
/usr/bin/python3 - "$SETTINGS" "$BIN_CMD" "$@" <<'PY'
import json, os, shlex, sys
path, bin_cmd, args = sys.argv[1], sys.argv[2], sys.argv[3:]
cmd = " ".join(["nohup", bin_cmd] + [shlex.quote(a) for a in args] + [">/dev/null 2>&1 &"])
data = {}
if os.path.exists(path) and os.path.getsize(path) > 0:
    with open(path) as f:
        data = json.load(f)
stop = data.setdefault("hooks", {}).setdefault("Stop", [])
hooks = [h for g in stop for h in g.get("hooks", []) if "ClaudeDance" in h.get("command", "")]
if hooks and all(h["command"] == cmd for h in hooks):
    print("ℹ️  Stop 훅이 이미 같은 옵션으로 등록되어 있습니다.")
    sys.exit(0)
if hooks:
    for h in hooks:
        h["command"] = cmd
    message = "✅ Stop 훅 옵션 변경 완료"
else:
    stop.append({"hooks": [{"type": "command", "command": cmd, "timeout": 5}]})
    message = "✅ Stop 훅 등록 완료"
with open(path, "w") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
    f.write("\n")
print(message + ": " + path)
print("   " + cmd)
PY

# 4) 미리보기
echo "💃 미리보기 실행!"
nohup "$DEST_DIR/ClaudeDance" "$@" >/dev/null 2>&1 &
echo "🎉 설치 끝. Claude Code 를 재시작하면 답변이 끝날 때마다 춤춥니다."
