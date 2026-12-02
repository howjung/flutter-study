# 시안 5 (취침 하나, PRD v19, 예시 데이터). 실행: python3 build5.py → mockup5.html
from pathlib import Path

CSS = """
*{box-sizing:border-box;margin:0;padding:0}
body{width:1760px;font-family:-apple-system,"Apple SD Gothic Neo",sans-serif;background:#d9dcea;padding:40px;display:grid;grid-template-columns:repeat(4,390px);gap:36px 40px;color:#171a33;font-variant-numeric:tabular-nums}
figcaption{font-size:17px;font-weight:700;margin:0 0 12px 8px;color:#333860}
.p{width:390px;height:844px;border-radius:48px;background:#f3f4fb;position:relative;overflow:hidden;padding:54px 20px 0;box-shadow:0 20px 44px #171a3326}
h1{font-size:28px;letter-spacing:-1px}
.sub{font-size:13px;color:#5d617f;margin-top:5px;line-height:1.5}
.card{background:#fff;border-radius:20px;padding:4px 18px;box-shadow:0 6px 18px #2a31600f;margin-top:12px}
.pad{padding:16px 18px}
.hero{background:linear-gradient(135deg,#4338ca,#6366f1);color:#fff;border-radius:22px;padding:18px 20px;margin-top:14px}
.hero small{font-size:13px;opacity:.85}.hero b{display:block;font-size:26px;letter-spacing:-1px;margin-top:3px}
.dots{display:flex;gap:8px;margin-top:12px}
.dots span{flex:1;border-radius:10px;padding:7px 0;text-align:center;font-size:12px;font-weight:700;background:#fff;color:#be2f42}.dots .k{color:#2f45b5}.dots .no{background:#ffffff26;color:#ffffffb3}
.seg{display:flex;background:#e3e5f2;border-radius:14px;padding:4px;margin-top:12px}
.seg span{flex:1;text-align:center;font-size:14px;padding:8px;border-radius:11px;color:#5d617f}
.seg .on{background:#fff;color:#4338ca;font-weight:800;box-shadow:0 2px 6px #171a3314}
.row{display:flex;justify-content:space-between;align-items:center;min-height:54px;font-size:15px}
.row+.row{border-top:1px solid #eceef6}.t{font-size:24px;font-weight:700;color:#4338ca}
.btn{display:block;text-align:center;border-radius:17px;padding:15px;font-size:16px;font-weight:700;background:#4338ca;color:#fff;margin-top:12px}
.btn.line{background:#fff;color:#4338ca;border:1.5px solid #c7c9ee}
.late{color:#be2f42}.early{color:#2f45b5}
.result{background:#fde8eb;color:#be2f42;border-radius:20px;padding:11px 18px;margin-top:12px;font-size:15px}.result b{font-size:30px;margin-right:8px}
.label{font-size:14px;font-weight:800;margin-top:18px;display:flex;justify-content:space-between}.label span{font-weight:500;color:#5d617f;font-size:13px}
.line2{display:flex;justify-content:space-between;align-items:center;min-height:42px;font-size:13px}.line2+.line2{border-top:1px solid #eceef6}.line2 b{font-size:13px}
.tl{position:relative;height:58px;margin:10px 4px 0}
.tl i{position:absolute;top:22px;height:10px;border-radius:6px}
.tl u{position:absolute;top:15px;width:4px;height:24px;border-radius:3px;background:#171a33}
.tl em{position:absolute;font-style:normal;font-size:11px;color:#5d617f;white-space:nowrap}
.opts{display:grid;grid-template-columns:1fr 1fr;gap:10px;margin-top:12px}
.opt{border-radius:18px;padding:13px 8px;text-align:center;background:#fff;border:1.5px solid #d5d7f3}
.opt b{display:block;font-size:23px;color:#4338ca}.opt span{display:block;font-size:12px;margin-top:4px;color:#5d617f}
.opt.over{background:#fde8eb;border-color:#f3b4bd}.opt.over b,.opt.over span{color:#be2f42;font-weight:800}
.ring{width:250px;height:250px;border-radius:50%;margin:24px auto 8px;background:conic-gradient(#4338ca 0 62%,#dfe1f3 62%);display:grid;place-items:center}
.ring div{width:214px;height:214px;border-radius:50%;background:#fff;display:grid;place-content:center;text-align:center}
.ring b{font-size:58px;letter-spacing:-2px}.ring small{font-size:14px;color:#5d617f}
.bottom{position:absolute;left:20px;right:20px;bottom:100px}
.end{background:linear-gradient(#fde0e4,#f3f4fb 55%)}
.dot{width:70px;height:70px;border-radius:50%;margin:28px auto 22px;border:10px solid #be2f42;background:#fff}
.big{font-size:27px;line-height:1.4;font-weight:800;letter-spacing:-1px;text-align:center;margin-bottom:14px}
.mid{text-align:center}.mid b{display:block;font-size:34px;letter-spacing:-1px}
.chips{display:flex;gap:10px;margin-top:16px}
.chips span{flex:1;text-align:center;padding:13px;border-radius:15px;background:#fff;border:1.5px solid #d5d7f3;font-size:15px}
.chips .on{background:#4338ca;border-color:#4338ca;color:#fff;font-weight:800}
.rec{display:flex;align-items:center;gap:12px;min-height:66px}.rec+.rec{border-top:1px solid #eceef6}
.rec i{width:6px;height:40px;border-radius:4px;background:#be2f42}.rec i.k{background:#2f45b5}
.rec div{flex:1;font-size:13px;line-height:1.7;white-space:nowrap}.rec b{display:block;font-size:15px}
.del{font-size:13px;color:#5d617f;padding:14px 2px}
.stats{display:flex;padding:15px 0}
.stats div{flex:1;text-align:center;font-size:12px;color:#5d617f}.stats div+div{border-left:1px solid #eceef6}
.stats b{display:block;font-size:24px;color:#171a33;margin-bottom:3px}
svg{display:block;width:100%}
.reason{display:grid;grid-template-columns:46px 1fr 30px;align-items:center;gap:10px;min-height:34px;font-size:13px}
.reason i{height:9px;border-radius:8px;background:linear-gradient(90deg,#4338ca 50%,#e7e9f6 50%)}.reason b{text-align:right}
.two{display:grid;grid-template-columns:1fr 1fr;gap:10px}.link{text-align:center;font-size:13px;color:#4338ca;text-decoration:underline;margin-top:12px}
.note{font-size:12px;color:#5d617f;margin-top:10px;text-align:center;line-height:1.6}
.empty{text-align:center;padding:42px 20px}.empty b{display:block;font-size:19px;margin:18px 0 8px}
.bars{display:flex;justify-content:center;align-items:flex-end;gap:10px;height:70px}.bars i{width:22px;border-radius:7px;border:2px dashed #b5b8dc}
.tabs{position:absolute;left:0;right:0;bottom:0;height:80px;display:flex;background:#fff;border-top:1px solid #e3e5ef;padding:0 10px}
.tabs span{flex:1;text-align:center;padding-top:20px;font-size:14px;color:#5d617f;position:relative}
.tabs .on{color:#4338ca;font-weight:800}
.tabs .on:before{content:"";position:absolute;top:-1px;left:28%;right:28%;height:3px;border-radius:3px;background:currentColor}
"""


def tabs(on):
    return '<nav class="tabs">' + ''.join(
        f'<span class="{"on" if t == on else ""}">{t}</span>' for t in ('오늘', '내역', '통계')) + '</nav>'


def screen(caption, body, tab=None, cls=''):
    return (f'<figure><figcaption>{caption}</figcaption><div class="p {cls}">'
            f'{body}{tabs(tab) if tab else ""}</div></figure>')


def opts(items):
    return '<div class="opts">' + ''.join(
        f'<div class="opt{" over" if "초과" in s else ""}"><b>{m}분</b><span>{s}</span></div>' for m, s in items) + '</div>'


def timeline(segments, marks, bed=None):
    """segments: (시작%, 길이%, 색), marks: (위치%, 글자), bed: 취침 선 위치%"""
    html = ''.join(f'<i style="left:{a}%;width:{w}%;background:{c}"></i>' for a, w, c in segments)
    if bed is not None:
        html += f'<u style="left:calc({bed}% - 2px)"></u>'
    for x, text in marks:
        shift = '0' if x == 0 else '-100%' if x >= 75 else '-50%'
        html += f'<em style="left:{x}%;top:42px;transform:translateX({shift})">{text}</em>'
    return f'<div class="tl">{html}</div>'


RECORDS = [('01:38', 'l', '15분 늦었어요', '12/1'),
           ('23:40', 'k', '103분 일찍 했어요', '11/30'),
           ('02:40', 'l', '77분 늦었어요', '11/29')]


def hero(title, big, dots):
    cells = ''.join(f'<span class="{"k" if d == "지킴" else ""}">{d}</span>' for d in dots)
    cells += '<span class="no">-</span>' * (7 - len(dots))
    return f'<div class="hero"><small>{title}</small><b>{big}</b><div class="dots">{cells}</div></div>'


screens = [
    screen('1. 오늘', '<h1>오늘</h1><div class="sub">약속한 취침 시각을 지키고 있는지 확인해요</div>'
           + hero('최근 기록 2건', '1번 지켰어요', ['늦음', '지킴']) +
           '<div class="card pad"><div class="row" style="min-height:34px">약속한 취침 시각<span class="t">01:23</span></div>'
           '<div class="sub">지금 00:43 · <b style="color:#171a33">취침까지 40분</b></div>'
           + timeline([(0, 100, '#c7c9ee')], [(0, '지금'), (100, '취침 01:23')], 99) + '</div>'
           '<div class="label">폰을 더 본다면</div>'
           + opts([(15, '끝나면 취침까지 25분'), (30, '끝나면 취침까지 10분'), (45, '취침 5분 초과'), (60, '취침 20분 초과')])
           + '<span class="btn">이제 잘게요</span>', '오늘'),
    screen('2. 타이머 진행', '<h1>폰 보는 중</h1><div class="sub">30분 선택 · 01:13에 끝나요</div>'
           '<div class="ring"><div><b>18:36</b><small>남은 시간</small></div></div>'
           '<div class="card pad"><b>끝나면 취침까지 10분</b>'
           + timeline([(0, 28, '#4338ca'), (28, 47, '#c7c9ee')], [(0, '시작 00:43'), (75, '끝 01:13'), (100, '취침 01:23')], 99)
           + '</div><div class="note">끝나는 시각에 알림으로 알려 드려요</div>'
           '<div class="bottom two"><span class="btn line">그만 보기</span><span class="btn">이제 잘게요</span></div>', '오늘'),
    screen('3. 시간 종료', '<div class="dot"></div><div class="big">약속한 시간이 지났어요.<br>정말 더 필요한가요?</div>'
           '<div class="card pad mid"><span class="sub">종료 후 2분 지남</span><b>취침까지 8분</b>'
           + timeline([(0, 75, '#4338ca'), (75, 5, '#be2f42')], [(0, '시작 00:43'), (75, '끝 01:13'), (100, '취침 01:23')], 99)
           + '</div><div class="bottom" style="bottom:40px"><span class="btn">이제 잘게요</span><span class="btn line">필요해요</span></div>', cls='end'),
    screen('4. 이유 고르고 더 보기', '<h1>더 필요한 이유</h1><div class="sub">이유를 골라야 시작할 수 있어요</div>'
           '<div class="chips"><span>연락</span><span>할 일</span><span class="on">그냥</span></div>'
           '<div class="card pad"><div class="sub">지금 01:15</div><b style="font-size:28px">취침까지 8분</b>'
           + timeline([(0, 100, '#c7c9ee')], [(0, '지금'), (100, '취침 01:23')], 99) + '</div>'
           '<div class="label">얼마나 더 볼까요?</div>'
           + opts([(15, '취침 7분 초과'), (30, '취침 22분 초과'), (45, '취침 37분 초과'), (60, '취침 52분 초과')])
           + '<div class="bottom" style="bottom:40px"><span class="btn line">이제 잘게요</span></div>'),
    screen('5. 취침 기록 확인', '<h1>오늘 기록</h1><div class="sub">잠자리에 드는 시각을 확인해 주세요</div>'
           '<div class="card"><div class="row">약속한 취침 시각<span class="t">01:23</span></div>'
           '<div class="row">잠자리에 드는 시각<span class="t">01:38</span></div></div>'
           '<div class="note">지금 시각을 채웠어요. 눌러서 고칠 수 있어요</div>'
           '<div class="result mid" style="padding:22px"><b style="margin:0;font-size:40px">15분</b>늦었어요</div>'
           '<div class="bottom" style="bottom:40px"><span class="btn">기록하기</span><span class="btn line">취소</span></div>'),
    screen('6. 기록한 뒤 오늘', '<h1>오늘</h1><div class="sub">약속한 취침 시각을 지키고 있는지 확인해요</div>'
           + hero('최근 기록 3건', '1번 지켰어요', ['늦음', '지킴', '늦음']) +
           '<div class="result"><b>15분</b>늦었어요</div>'
           '<div class="card pad"><div class="row" style="min-height:34px">약속한 취침 시각<span class="t">01:23</span></div>'
           '<div class="sub">지금 01:38 · <b class="late">취침 시각이 15분 지났어요</b></div></div>'
           '<div class="label">폰을 더 본다면</div>'
           + opts([(15, '취침 30분 초과'), (30, '취침 45분 초과'), (45, '취침 60분 초과'), (60, '취침 75분 초과')])
           + '<span class="btn">이제 잘게요</span>', '오늘'),
    screen('7. 내역', '<h1>내역</h1>'
           '<div class="card stats"><div><b class="early">1건</b>지킴</div><div><b class="late">2건</b>늦음</div></div>'
           '<div class="label">기록 목록 · 3건</div><div class="card" style="margin-top:8px">'
           + ''.join(f'<div class="rec"><i class="{c}"></i><div>{d} · 목표 01:23 · 실제 {b}<b class="{"early" if c == "k" else "late"}">{m}</b></div>'
                     '<span class="del">삭제</span></div>' for b, c, m, d in RECORDS) + '</div>', '내역'),
    screen('8. 통계', '<h1>통계</h1>'
           '<div class="hero"><small>최근 3건 중</small><b>2건이 늦었어요</b></div>'
           '<div class="card stats"><div><b>33%</b>지킨 비율</div><div><b>2번</b>늦은 횟수</div><div><b>46분</b>평균 지각</div></div>'
           '<div class="card pad"><div class="sub" style="margin:0 0 8px">최근 7건 · 선 위는 늦음, 아래는 일찍</div>'
           '<svg viewBox="0 0 300 200" font-size="12" font-weight="700" text-anchor="middle">'
           '<rect x="35" y="30" width="34" height="62" rx="7" fill="#d4485a"/><text x="52" y="20" fill="#be2f42">+77</text>'
           '<rect x="133" y="92" width="34" height="84" rx="7" fill="#5568cf"/><text x="150" y="193" fill="#2f45b5">-103</text>'
           '<rect x="231" y="80" width="34" height="12" rx="5" fill="#d4485a"/><text x="248" y="70" fill="#be2f42">+15</text>'
           '<path d="M8 92H292" stroke="#8c90b0" stroke-dasharray="5 5"/></svg></div>'
           '<div class="card" style="padding:8px 18px"><div class="line2"><b>폰을 더 본 횟수</b><b>2번</b></div>'
           '<div class="reason">연락<i></i><b>1번</b></div><div class="reason">그냥<i></i><b>1번</b></div></div>'
           '<div class="note">12시간 넘게 늦으면 정확하지 않아요</div>', '통계'),
]

Path(__file__).with_name('mockup5.html').write_text(
    f'<!doctype html><html lang="ko"><head><meta charset="utf-8"><title>시안 5 (예시 데이터)</title><style>{CSS}</style></head>'
    f'<body>{"".join(screens)}</body></html>', encoding='utf-8')
