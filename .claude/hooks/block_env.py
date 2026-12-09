#!/usr/bin/env python3
"""PreToolUse フック: .env 系ファイルへのアクセスをブロックする（*.example は許可）。
終了コード 2 で Claude Code がツール実行を中止し、stderr の内容が Claude に伝わる。"""
import json, re, sys

ENV_FILE = re.compile(r'(^|[\s/"\'=<>|;&(])\.env(\.[\w.-]+)?(?=$|[\s"\';|&)<>])')

def is_blocked_path(path: str) -> bool:
    name = path.rstrip('/').split('/')[-1]
    return (name == '.env' or name.startswith('.env.')) and not name.endswith('.example')

def main():
    try:
        data = json.load(sys.stdin)
    except Exception:
        return 0
    tool = data.get('tool_name', '')
    inp = data.get('tool_input', {}) or {}
    if tool == 'Bash':
        cmd = inp.get('command', '')
        for m in ENV_FILE.finditer(cmd):
            token = m.group(0).strip(' "\'=<>|;&(')
            if not token.endswith('.example'):
                print(f'ブロック: .env 系ファイル（{token}）を扱うコマンドは実行できません。値が必要なら人間に依頼してください。', file=sys.stderr)
                return 2
        return 0
    path = inp.get('file_path') or inp.get('notebook_path') or inp.get('path') or ''
    if path and is_blocked_path(path):
        print(f'ブロック: {path} は .env 系ファイルのため読み書きできません（*.example のみ編集可）。', file=sys.stderr)
        return 2
    return 0

if __name__ == '__main__':
    sys.exit(main())
