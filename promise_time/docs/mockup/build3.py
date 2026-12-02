# 시안 3 (PRD v18 기준, 예시 데이터). 실행: python3 build3.py → mockup3.html
from pathlib import Path

CSS = """
*{box-sizing:border-box;margin:0;padding:0}
body{width:1760px;font-family:-apple-system,"Apple SD Gothic Neo",sans-serif;background:#dcdfea;padding:40px;display:grid;grid-template-columns:repeat(4,390px);gap:36px 40px;color:#171a33;font-variant-numeric:tabular-nums}
figcaption{font-size:17px;font-weight:700;margin:0 0 12px 8px;color:#333860}
.p{width:390px;height:844px;border-radius:48px;background:#f4f5fa;position:relative;overflow:hidden;padding:62px 22px 0;box-shadow:0 20px 44px #171a3326}
.p.night{background:linear-gradient(180deg,#171b3d,#0b0d1c 70%);color:#f3f4ff}
h1{font-size:30px;letter-spacing:-1px}
.sub{font-size:14px;color:#7d819e;margin-top:6px;line-height:1.5}.night .sub{color:#9aa0c8}
.seg{display:flex;background:#e6e8f2;border-radius:14px;padding:4px;margin:20px 0 14px}
.seg span{flex:1;text-align:center;font-size:14px;padding:9px;border-radius:11px;color:#6f7394}
.seg .on{background:#fff;color:#343e9c;font-weight:700;box-shadow:0 2px 6px #171a3314}
.card{background:#fff;border-radius:22px;padding:6px 20px;box-shadow:0 6px 20px #2a31600f;margin-bottom:14px}
.night .card{background:#ffffff0f;box-shadow:none}
.row{display:flex;justify-content:space-between;align-items:center;min-height:62px;font-size:15px}
.row+.row{border-top:1px solid #eceef6}.night .row+.row{border-color:#ffffff14}
.t{font-size:27px;font-weight:700;color:#343e9c}.night .t{color:#fff}
.btn{display:block;text-align:center;border-radius:18px;padding:17px;font-size:16px;font-weight:700;background:#343e9c;color:#fff}
.night .btn{background:#8f9bff;color:#101331}
.btn.line,.night .btn.line{background:none;border:1.5px solid #ffffff40;color:#d5d8f5;margin-top:10px}
.bottom{position:absolute;left:22px;right:22px;bottom:104px}
.late{color:#c8374a}.early{color:#3f55c4}.night .late{color:#ff8a94}
.result{background:#fdeaec;color:#c8374a;border-radius:22px;padding:20px;margin-top:14px;font-size:15px}.result b{font-size:38px;margin-right:8px;letter-spacing:-1px}
.hero{text-align:center;margin:26px 0 22px}.hero small{display:block;font-size:14px;color:#9aa0c8}.hero b{display:block;font-size:46px;letter-spacing:-2px;margin-top:6px}
.opts{display:grid;grid-template-columns:1fr 1fr;gap:12px}
.opt{border-radius:20px;padding:16px 8px;text-align:center;background:#ffffff12;border:1.5px solid transparent}
.opt b{display:block;font-size:24px}.opt span{display:block;font-size:12px;margin-top:6px;color:#aab0d8}
.opt.over{background:#ff5d6c1f;border-color:#ff5d6c66}.opt.over span{color:#ff8a94;font-weight:700}
.dev{text-align:center;font-size:13px;color:#7f85ad;margin-top:16px;text-decoration:underline}
.ring{width:270px;height:270px;border-radius:50%;margin:44px auto 34px;background:conic-gradient(#8f9bff 0 62%,#ffffff17 62%);display:grid;place-items:center}
.ring div{width:242px;height:242px;border-radius:50%;background:#13162f;display:grid;place-content:center;text-align:center}
.ring b{font-size:62px;letter-spacing:-2px}.ring small{font-size:14px;color:#9aa0c8}
.center{text-align:center}
.dot{width:84px;height:84px;border-radius:50%;margin:60px auto 34px;border:10px solid #ff5d6c;background:#ff5d6c33}
.big{font-size:29px;line-height:1.4;font-weight:800;letter-spacing:-1px}
.chips{display:flex;gap:10px;margin:18px 0 24px}
.chips span{flex:1;text-align:center;padding:13px;border-radius:16px;background:#ffffff12;font-size:15px;color:#c3c7ea}
.chips .on{background:#8f9bff;color:#101331;font-weight:800}
.label{font-size:14px;font-weight:700;margin:24px 0 10px}
.rec{display:flex;justify-content:space-between;align-items:center;min-height:62px;gap:8px}
.rec+.rec{border-top:1px solid #eceef6}
.rec div{font-size:13px;line-height:1.6;white-space:nowrap}.rec b{display:block}
.del{font-size:13px;color:#9a9db5;padding:12px 4px}
.dim{position:absolute;inset:0;background:#0b0d1c8c;display:grid;place-items:center;z-index:2}
.dialog{width:300px;background:#fff;border-radius:24px;padding:26px 20px 16px;text-align:center;color:#171a33}
.dialog b{font-size:18px}.dialog p{font-size:12px;color:#7d819e;margin:10px 0 20px;line-height:1.6}
.dialog div{display:flex;gap:10px}.dialog span{flex:1;padding:13px;border-radius:14px;background:#eceef6;font-weight:700;font-size:15px}.dialog .go{background:#c8374a;color:#fff}
.stats{display:flex;padding:18px 0}
.stats div{flex:1;text-align:center;font-size:12px;color:#7d819e}.stats div+div{border-left:1px solid #eceef6}
.stats b{display:block;font-size:25px;color:#171a33;margin-bottom:4px}
.chart{padding:14px 20px 12px}.chart p,.note{font-size:12px;color:#7d819e}
svg{display:block;width:100%;margin-top:6px}
.reason{display:grid;grid-template-columns:52px 1fr 32px;align-items:center;gap:10px;min-height:44px;font-size:14px}
.reason i{height:8px;border-radius:8px;background:linear-gradient(90deg,#343e9c 50%,#eceef6 50%)}.reason b{text-align:right}
.tabs{position:absolute;left:0;right:0;bottom:0;height:82px;display:flex;background:#fff;border-top:1px solid #e3e5ef;padding:0 10px}
.night .tabs{background:#0b0d1c;border-color:#ffffff14}
.tabs span{flex:1;text-align:center;padding-top:20px;font-size:14px;color:#9a9db5;position:relative}
.tabs .on{color:#343e9c;font-weight:800}.night .tabs .on{color:#fff}
.tabs .on:before{content:"";position:absolute;top:-1px;left:28%;right:28%;height:3px;border-radius:3px;background:currentColor}
"""


def tabs(on):
    return '<nav class="tabs">' + ''.join(
        f'<span class="{"on" if t == on else ""}">{t}</span>' for t in ('오늘', '타이머', '내역', '통계')) + '</nav>'


def screen(caption, body, tab=None, night=False):
    return (f'<figure><figcaption>{caption}</figcaption><div class="p{" night" if night else ""}">'
            f'{body}{tabs(tab) if tab else ""}</div></figure>')


def opts(items):
    return '<div class="opts">' + ''.join(
        f'<div class="opt{" over" if "초과" in s else ""}"><b>{m}분</b><span>{s}</span></div>' for m, s in items) + '</div>'


def records(dialog=''):
    rows = [('01:23', '01:38', 'late', '15분 늦었어요'),
            ('01:23', '23:40', 'early', '103분 일찍 했어요'),
            ('01:23', '02:40', 'late', '77분 늦었어요')]
    body = ('<h1>내역</h1><div class="seg"><span>전체</span><span class="on">취침</span><span>출근</span></div>'
            '<div class="label">기록 목록 · 3건</div><div class="card">' + ''.join(
                f'<div class="rec"><div>취침 · 목표 {a} · 실제 {b}<b class="{c}">{m}</b></div><span class="del">삭제</span></div>'
                for a, b, c, m in rows) + '</div>')
    return body + dialog


screens = [
    screen('1. 오늘', '<h1>오늘</h1><div class="sub">오늘 정한 시각과 실제로 한 시각을 선택해 주세요</div>'
           '<div class="seg"><span class="on">취침</span><span>출근</span></div>'
           '<div class="card"><div class="row">오늘 정한 시각은?<span class="t">01:23</span></div>'
           '<div class="row">실제로 한 시각은?<span class="t">02:40</span></div></div>'
           '<span class="btn">기록</span><div class="result"><b>77분</b>늦었어요</div>', '오늘'),
    screen('2. 타이머 시작', '<h1>폰 보기</h1><div class="card" style="margin-top:20px"><div class="row">취침 시각<span class="t">01:23</span></div></div>'
           '<div class="hero"><small>지금 00:43</small><b>취침까지 40분</b></div>'
           + opts([(15, '끝나면 취침까지 25분'), (30, '끝나면 취침까지 10분'), (45, '취침 5분 초과'), (60, '취침 20분 초과')])
           + '<div class="dev">시험용 1분 (개발용)</div>', '타이머', True),
    screen('3. 타이머 진행', '<h1>폰 보는 중</h1><div class="sub">30분 선택 · 01:13에 끝나요</div>'
           '<div class="ring"><div><b>18:36</b><small>남은 시간</small></div></div>'
           '<div class="center sub">끝나면 취침까지 10분<br>끝나는 시각에 알림으로 알려 드려요</div>'
           '<div class="bottom"><span class="btn line">그만 보기</span></div>', '타이머', True),
    screen('4. 시간 종료', '<div class="center"><div class="dot"></div><div class="big">약속한 시간이 지났어요.<br>정말 더 필요한가요?</div>'
           '<div class="hero"><small>종료 후 2분 지남</small><b>취침까지 8분</b></div></div>'
           '<div class="bottom" style="bottom:42px"><span class="btn">필요하지 않아요</span><span class="btn line">필요해요</span></div>', night=True),
    screen('5. 이유 고르고 더 보기', '<h1>더 필요한 이유</h1><div class="chips"><span>연락</span><span>할 일</span><span class="on">그냥</span></div>'
           '<div class="sub">지금 01:15 · 취침 01:23</div><div class="hero"><small>얼마나 더 볼까요?</small></div>'
           + opts([(15, '취침 7분 초과'), (30, '취침 22분 초과'), (45, '취침 37분 초과'), (60, '취침 52분 초과')])
           + '<div class="bottom" style="bottom:42px"><span class="btn line">그만 볼게요</span></div>', night=True),
    screen('6. 내역', records(), '내역'),
    screen('7. 삭제 확인', records('<div class="dim"><div class="dialog"><b>이 기록을 지울까요?</b>'
           '<p>취침 · 목표 01:23 · 실제 01:38</p><div><span>취소</span><span class="go">지우기</span></div></div></div>'), '내역'),
    screen('8. 통계', '<h1>통계</h1><div class="seg"><span class="on">취침</span><span>출근</span></div>'
           '<div class="card stats"><div><b>33%</b>지킨 비율</div><div><b>2번</b>늦은 횟수</div><div><b>46분</b>평균 지각</div></div>'
           '<div class="card chart"><p>최근 7건 · 선 위는 늦음, 아래는 일찍</p><svg viewBox="0 0 300 220" font-size="12" font-weight="700" text-anchor="middle">'
           '<rect x="35" y="33" width="34" height="67" rx="7" fill="#e0606e"/><text x="52" y="24" fill="#c8374a">+77</text>'
           '<rect x="133" y="100" width="34" height="90" rx="7" fill="#6476d6"/><text x="150" y="208" fill="#3f55c4">-103</text>'
           '<rect x="231" y="87" width="34" height="13" rx="5" fill="#e0606e"/><text x="248" y="78" fill="#c8374a">+15</text>'
           '<path d="M8 100H292" stroke="#9a9db5" stroke-dasharray="5 5"/></svg></div>'
           '<div class="card" style="padding:10px 20px"><div class="reason" style="display:flex;justify-content:space-between"><span>폰을 더 본 횟수</span><b>2번</b></div>'
           '<div class="reason">연락<i></i><b>1번</b></div><div class="reason">그냥<i></i><b>1번</b></div></div>'
           '<div class="note">12시간 넘게 늦으면 정확하지 않아요</div>', '통계'),
]

Path(__file__).with_name('mockup3.html').write_text(
    f'<!doctype html><html lang="ko"><head><meta charset="utf-8"><title>시안 3 (예시 데이터)</title><style>{CSS}</style></head>'
    f'<body>{"".join(screens)}</body></html>', encoding='utf-8')
