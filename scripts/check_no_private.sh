#!/bin/sh
# 上传前的隐私闸门：扫「已跟踪文件」的内容，而不是靠 .gitignore。
#
# 为什么需要：.gitignore 只拦「未跟踪 + 文件名匹配」的东西。一旦某个文件被
# `git add` 进去（截图、uiautomator dump、日志、口令文件、带本机路径的草稿），
# ignore 规则对它完全无效；推上去之后就永久留在历史里。
#
# 用法：sh scripts/check_no_private.sh   （CI 里在构建前跑；本地提交前也可跑）
# 命中即 exit 1，输出 路径:行号:命中片段。
set -u

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT" || exit 2

# 只扫文本类；二进制与 .git 不碰。
# docs/RELEASE-*.md 是历史发布说明（已公开多年，记录的是 App 自身行为），路径规则对它放行，
# 其余规则照常扫。
# 扫描器自身不参与扫描（它必然包含要查的字面量）
FILES=$(git ls-files | grep -vE '\.(png|jpg|jpeg|gif|webp|apk|jar|dex|so|zip|ttf|otf|woff2?)$' \
        | grep -vx 'scripts/check_no_private.sh')
FILES_NOHIST=$(printf '%s\n' "$FILES" | grep -vE '^docs/RELEASE-')

fail=0
hit() {
    fail=1
    printf '%s\n' "$1"
}

# 1) 本机/宿主机路径。路径在运行时拼出来，避免本文件自己被 pre-commit 钩子拦下
#    （钩子查的就是这些字面量）。
P_WORK="/work""space/"
P_TMP="/data/local""/tmp/"
P_USER="/data/user""/0/"
P_DATA="/data/data/"
P_ROOT="/root/"
for p in "$P_WORK" "$P_TMP" "$P_USER" "$P_DATA" "$P_ROOT"; do
    out=$(printf '%s\n' "$FILES_NOHIST" | xargs grep -nH -F "$p" 2>/dev/null | grep -v '^scripts/check_no_private.sh:')
    [ -n "$out" ] && hit "$out"
done

# 2) Android 应用私有标识：u0_a123 这类 uid、设备型号、序列号
out=$(printf '%s\n' "$FILES" | xargs grep -nHE 'u0_a[0-9]{2,}' 2>/dev/null)
[ -n "$out" ] && hit "$out"
out=$(printf '%s\n' "$FILES" | xargs grep -nHE '2410DPN|ro\.serialno|[A-Z0-9]{8}-[0-9A-F]{4}-[0-9A-F]{4}' 2>/dev/null)
[ -n "$out" ] && hit "$out"

# 3) 凭据形态：GitHub token、私钥块、常见口令赋值
out=$(printf '%s\n' "$FILES" | xargs grep -nHE 'gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|-----BEGIN [A-Z ]*PRIVATE KEY-----' 2>/dev/null)
[ -n "$out" ] && hit "$out"
out=$(printf '%s\n' "$FILES" | xargs grep -nHE '(storepass|ks-pass|key-pass|password|口令)[[:space:]]*[:=][[:space:]]*[^$"'"'"'[:space:]]{4,}' 2>/dev/null | grep -viE 'pass:android|pass:\$|口令写在|password 字段|口令与|口令为 \$ENV')
[ -n "$out" ] && hit "$out"

# 4) 邮箱与真实姓名类（占位符放行）
out=$(printf '%s\n' "$FILES" | xargs grep -nHE '[A-Za-z0-9._%+-]+@(gmail|qq|outlook|foxmail|163)\.com' 2>/dev/null | grep -viE 'users\.noreply\.github\.com|example\.com')
[ -n "$out" ] && hit "$out"

if [ "$fail" = 0 ]; then
    echo "隐私扫描：未发现本机路径 / 凭据 / 私有标识（扫 $(printf '%s\n' "$FILES" | wc -l) 个已跟踪文件）"
    exit 0
fi
echo
echo "以上内容不该出现在公开仓库。改文件或加 .gitignore（已跟踪的要 git rm --cached）。" >&2
exit 1
