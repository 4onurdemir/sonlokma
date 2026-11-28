#!/usr/bin/env python3
"""Tema tokenları (AppColors.*, AppTextStyles.*) getter olduğu için `const` ifade içinde
kullanılamaz. Bu betik `dart analyze` çıktısındaki const hatalarını MEKANİK düzeltir:

  * hatayı saran en içteki `const` anahtar sözcüğünü kaldırır
    (`const Text(..., style: AppTextStyles.h1)` → `Text(...)`),
  * yerel `const x = <token içeren ifade>` bildirimini `final`, `static const` / üst düzey const'ı
    getter yapar (`static TextStyle get x => ...`; `final` paleti ilk erişimde dondururdu),
  * `this.renk = AppColors.x` varsayılan parametresini `Color? renk` + başlatıcı listesinde
    `renk = renk ?? AppColors.x` yapar (kurucu const olmaktan çıkar),
  * hata kalmayınca `dart fix --apply` ile const'ı mümkün olan alt ifadelere geri koyar.

Kullanım (repo kökünden, argümansız; hata kalmayana dek kendi döner):

    python3 tool/deconst.py

Çıkış kodu 0: const hatası kalmadı. 1: elle bakılması gereken hata var (listelenir).
Yalnız `lib/` ve `test/` altındaki .dart dosyalarına dokunur; biçimlendirme yapmaz.
"""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TARGETS = [d for d in ('lib', 'test') if (ROOT / d).is_dir()]
MAX_ROUNDS = 40

# Bu kodlar "const bağlamında sabit olmayan değer" ailesidir.
CONST_CODES = re.compile(
    r'CONST_|NON_CONSTANT_|INVALID_CONSTANT|CONSTANT_PATTERN|NOT_CONSTANT', re.I
)
FIX_CODES = 'prefer_const_constructors,prefer_const_literals_to_create_immutables,prefer_const_declarations,unnecessary_const'

OPEN, CLOSE = '([{', ')]}'
WARNINGS = []  # tipi çıkarılamayan static/üst düzey const → final (satır no); elle getter yapılmalı


def analyze():
    """(dosya, satır, sütun, kod, mesaj) listesi; yalnız const ailesi hataları."""
    proc = subprocess.run(
        ['dart', 'analyze', '--format=machine', *TARGETS],
        cwd=ROOT, capture_output=True, text=True,
    )
    errors = []
    for line in (proc.stdout + proc.stderr).splitlines():
        parts = line.split('|')
        if len(parts) < 8 or parts[0] != 'ERROR':
            continue
        code, path, row, col, msg = parts[2], parts[3], int(parts[4]), int(parts[5]), parts[7]
        if CONST_CODES.search(code):
            errors.append((path, row, col, code, msg))
    return errors


def mask(src):
    """Dize ve yorumları aynı uzunlukta boşlukla örter (ayraç sayımı şaşmasın)."""
    out = list(src)
    i, n = 0, len(src)

    def blank(a, b):
        for k in range(a, b):
            if out[k] != '\n':
                out[k] = ' '

    while i < n:
        c = src[i]
        if src.startswith('//', i):
            j = src.find('\n', i)
            j = n if j < 0 else j
            blank(i, j)
            i = j
        elif src.startswith('/*', i):
            j = src.find('*/', i + 2)
            j = n if j < 0 else j + 2
            blank(i, j)
            i = j
        elif c in '\'"':
            raw = i > 0 and src[i - 1] == 'r'
            q = src[i:i + 3] if src[i:i + 3] in ("'''", '"""') else c
            j = i + len(q)
            while j < n:
                if not raw and src[j] == '\\':
                    j += 2
                    continue
                if src.startswith(q, j):
                    j += len(q)
                    break
                j += 1
            blank(i + 1, min(j, n) - 1)  # tırnaklar kalsın, içerik silinsin
            i = j
        else:
            i += 1
    return ''.join(out)


def opener_stack(masked, offset):
    """offset'i saran açılmış-kapanmamış ayraçların konumları (dıştan içe)."""
    stack = []
    for i in range(offset):
        ch = masked[i]
        if ch in OPEN:
            stack.append(i)
        elif ch in CLOSE and stack:
            stack.pop()
    return stack


def matching_close(masked, open_pos):
    depth = 0
    for i in range(open_pos, len(masked)):
        ch = masked[i]
        if ch in OPEN:
            depth += 1
        elif ch in CLOSE:
            depth -= 1
            if depth == 0:
                return i
    return -1


# `const Foo(`, `const Foo.bar(`, `const a.Foo<T>(`, `const [`, `const <T>[`, `const {`
CONST_BEFORE_OPENER = re.compile(r'\bconst\s+(?:[\w.]+)?\s*(?:<[^;(){}=]*>)?\s*$')
# `const x =`, `static const Type x =`, `const List<T> x =`
CONST_DECL = re.compile(r'\bconst\b(?=\s+(?:[\w.<>?, ]+\s+)?\w+\s*=(?!=))')
BALANCED = re.compile(r'\([^()\[\]{}]*\)|\[[^()\[\]{}]*\]|\{[^()\[\]{}]*\}')


def flatten(segment):
    """Kapanmış iç ayraç gruplarını aynı uzunlukta '_' ile örter."""
    prev = None
    while prev != segment:
        prev = segment
        segment = BALANCED.sub(lambda m: '_' * len(m.group()), segment)
    return segment


DECL_PARTS = re.compile(r'const\s+(?:(?P<type>[\w.<>?, ]+?)\s+)?(?P<name>\w+)\s*=\s*(?P<init>[A-Z]\w*)?')


def is_static(masked, const_pos):
    return masked[:const_pos].rstrip().endswith('static')


def decl_edit(masked, start, end, member):
    """Yerel `const x = ...` → `final`. Üst düzey / `static const` ise `final` paleti ilk erişimde
    dondurur (tema değişince eski renk kalır); o yüzden getter yapılır: `static Tip get x => ...`."""
    if not member:
        return (start, end, 'final')
    m = DECL_PARTS.match(masked, start)
    kind = m and (m.group('type') or m.group('init'))
    if not kind:
        WARNINGS.append(masked.count('\n', 0, start) + 1)
        return (start, end, 'final')
    return (start, m.end() - len(m.group('init') or ''), '%s get %s => ' % (kind, m.group('name')))


def find_const_edit(masked, offset):
    """Hata konumunu saran en içteki const için (başlangıç, bitiş, yeni_metin) ya da None."""
    stack = opener_stack(masked, offset)
    bounds = stack + [offset]
    for k in range(len(stack), -1, -1):
        seg_start = stack[k - 1] + 1 if k > 0 else 0
        seg_end = bounds[k]
        seg = flatten(masked[seg_start:seg_end])
        cut = max(seg.rfind(';'), seg.rfind('}'))
        stmt = seg[cut + 1:]
        base = seg_start + cut + 1
        m = None
        for m in CONST_DECL.finditer(stmt):
            pass
        if m:
            return decl_edit(masked, base + m.start(), base + m.end(), member=(k == 0 or is_static(masked, base + m.start())))
        if k > 0:
            op = stack[k - 1]
            m = CONST_BEFORE_OPENER.search(masked[:op])
            if m:
                # kurucu BİLDİRİMİ (`const Foo({...});`) sınıf üyesi konumundadır: öncesi `;`, `{`, `}`.
                # Çağrının öncesinde ise `:`, `(`, `,`, `=`, `?`, `=>`, `return` vb. olur.
                before = masked[:m.start()].rstrip()
                if masked[op] == '(' and (not before or before[-1] in ';{}'):
                    continue
                end = m.start() + len('const')
                while end < len(masked) and masked[end] in ' \t':
                    end += 1
                return (m.start(), end, '')
    return None


DEFAULT_PARAM = re.compile(r'\bthis\.(\w+)\s*=\s*')


def fix_default_value(src, masked, offset):
    """`this.x = AppColors.y` → `Tip? x` + `: x = x ?? AppColors.y`. Düzenleme listesi ya da None."""
    stack = opener_stack(masked, offset)
    paren = next((p for p in reversed(stack) if masked[p] == '('), None)
    if paren is None:
        return None
    head = None
    for head in DEFAULT_PARAM.finditer(masked, paren, offset + 1):
        pass
    if head is None:
        return None
    name = head.group(1)
    # varsayılan ifadenin sonu: aynı derinlikteki ilk `,` ya da kapanış
    depth, end = 0, head.end()
    while end < len(masked):
        ch = masked[end]
        if ch in OPEN:
            depth += 1
        elif ch in CLOSE:
            if depth == 0:
                break
            depth -= 1
        elif ch == ',' and depth == 0:
            break
        end += 1
    expr = src[head.end():end].strip()
    field = re.search(r'\bfinal\s+([\w.<>?, ]+?)\s+%s\s*;' % re.escape(name), masked)
    if not field:
        return None
    ftype = field.group(1).rstrip('?')
    close = matching_close(masked, paren)
    edits = [(head.start(), end, '%s? %s' % (ftype, name))]
    init = '%s = %s ?? %s' % (name, name, expr)
    tail = masked[close + 1:]
    stripped = tail.lstrip()
    pad = len(tail) - len(stripped)
    if stripped.startswith(':'):
        pos = close + 1 + pad + 1
        edits.append((pos, pos, ' %s,' % init))
    else:
        edits.append((close + 1, close + 1, ' : %s' % init))
    m = CONST_BEFORE_OPENER.search(masked[:paren])
    if m:
        cend = m.start() + len('const')
        while masked[cend] in ' \t':
            cend += 1
        edits.append((m.start(), cend, ''))
    return edits


def to_offset(src, row, col):
    lines = src.split('\n')
    return sum(len(line) + 1 for line in lines[:row - 1]) + col - 1


def fix_round(errors):
    """Bir tur düzeltme. (değişen dosya sayısı, çözülemeyen hatalar)."""
    by_file = {}
    for err in errors:
        by_file.setdefault(err[0], []).append(err)
    changed, unresolved = 0, []
    for path, errs in by_file.items():
        file = Path(path)
        src = file.read_text(encoding='utf-8')
        masked = mask(src)
        edits = {}
        for _, row, col, code, msg in errs:
            off = to_offset(src, row, col)
            found = None
            if 'DEFAULT_VALUE' in code.upper():
                found = fix_default_value(src, masked, off)
            if found is None and re.match(r'const\b[ \t]*', masked[off:]):
                # hata doğrudan `const` sözcüğünde (ör. const olmayan kurucuya `const Foo()`)
                found = [(off, off + re.match(r'const\b[ \t]*', masked[off:]).end(), '')]
            if found is None:
                one = find_const_edit(masked, off)
                found = [one] if one else None
            if found is None:
                unresolved.append((path, row, col, code, msg))
                continue
            for start, end, text in found:
                edits.setdefault((start, end), text)
        while WARNINGS:
            print('deconst: UYARI %s:%d static/üst düzey const → final oldu; paleti dondurur, getter yap.'
                  % (path, WARNINGS.pop()))
        if not edits:
            continue
        # çakışan aralıkları at (aynı tur içinde bir dosyada örtüşen iki düzenleme olmasın)
        ordered, last_start = [], None
        for (start, end), text in sorted(edits.items(), reverse=True):
            if last_start is not None and end > last_start:
                continue
            ordered.append((start, end, text))
            last_start = start
        for start, end, text in ordered:
            src = src[:start] + text + src[end:]
        file.write_text(src, encoding='utf-8')
        changed += 1
    return changed, unresolved


def restore_const():
    """Kaldırılan dış const yüzünden const'ını yitiren alt ifadelere const'ı geri koyar."""
    for _ in range(4):
        proc = subprocess.run(
            ['dart', 'fix', '--apply', '--code=' + FIX_CODES],
            cwd=ROOT, capture_output=True, text=True,
        )
        out = proc.stdout + proc.stderr
        if proc.returncode != 0:
            print('deconst: dart fix çalışmadı:\n' + out.strip())
            break
        if 'Nothing to fix' in out:
            break


def main():
    unresolved = []
    for round_no in range(1, MAX_ROUNDS + 1):
        errors = analyze()
        if not errors:
            print('deconst: const hatası kalmadı (%d tur).' % (round_no - 1))
            restore_const()
            left = analyze()
            if left:  # dart fix yanlış yere const koyduysa bir tur daha
                fix_round(left)
                left = analyze()
            if left:
                unresolved = left
                break
            print('deconst: dart fix ile const mümkün olan alt ifadelere geri konuldu.')
            return 0
        changed, unresolved = fix_round(errors)
        print('deconst: tur %d, %d hata, %d dosya düzeltildi.' % (round_no, len(errors), changed))
        if changed == 0:
            break
    print('deconst: ELLE bakılacak %d hata:' % len(unresolved))
    for path, row, col, code, msg in unresolved:
        try:
            path = str(Path(path).relative_to(ROOT))
        except ValueError:
            pass
        print('  %s:%d:%d  %s  %s' % (path, row, col, code, msg))
    return 1


if __name__ == '__main__':
    sys.exit(main())
