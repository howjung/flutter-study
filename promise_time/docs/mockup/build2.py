import re
base = open('mockup.html', encoding='utf-8').read()
style = base.split('<style>')[1].split('</style>')[0] + '''
body{display:grid;grid-template-columns:repeat(3,360px);gap:32px}
.phone{height:760px;padding-top:30px}
.bar{display:flex;justify-content:space-between;align-items:center;font-size:13px;margin-bottom:18px;color:#3f4aa0;font-weight:700}
.bar b{color:#1d2140;font-size:15px}.bar i{font-style:normal;width:36px}
.tabs{left:0;right:0;bottom:0;border-radius:0;padding:0 12px 18px;box-shadow:none;border-top:1px solid #e3e5ef}
.tabs span{border-radius:0;padding:17px 0 12px;position:relative}
.tabs .on{background:none;color:#3f4aa0}
.tabs .on:before{content:"";position:absolute;top:-1px;left:25%;right:25%;height:3px;border-radius:0 0 3px 3px;background:#3f4aa0}
.drawer{z-index:1}
.left{background:#e9ebf9;border-radius:18px;padding:14px 18px;margin-bottom:12px}
.left p{font-size:12px;color:#6a6f99}.left b{display:block;font-size:22px;color:#2f387f;margin-top:3px}
.left div{display:flex;justify-content:space-between;align-items:center;border-top:1px solid #d6d9f0;margin-top:11px;padding-top:10px;font-size:12px;color:#6a6f99}
.left em{font-style:normal;font-weight:700;color:#3f4aa0}.seg{margin-top:14px}
.chips{display:flex;gap:6px;margin-top:10px}
.chips span{font-size:12px;padding:7px 12px;border-radius:20px;background:#fff;color:#74789a}
.chips .on{background:#e5e7f7;color:#3f4aa0;font-weight:700}
.now{font-size:11px;background:#eef0fa;color:#3f4aa0;border-radius:8px;padding:4px 8px;margin-left:auto;margin-right:12px;font-weight:700}
.del{color:#b0b3c6;font-size:12px;margin-left:12px}
.meter{height:6px;border-radius:6px;background:#eef0f6;width:150px;overflow:hidden}.meter u{display:block;height:6px;background:#e0737c}
.sw{width:42px;height:24px;border-radius:20px;background:#dfe1ec;position:relative}.sw:after{content:"";position:absolute;width:18px;height:18px;border-radius:9px;background:#fff;top:3px;left:3px}
.dim{position:absolute;inset:0;background:#1d214066}
.drawer{position:absolute;left:0;top:0;bottom:0;width:250px;background:#fff;padding:60px 24px}
.drawer p{padding:15px 0;border-bottom:1px solid #eef0f6;font-size:14px}.drawer h1{margin-bottom:14px;font-size:20px}
'''
chart = re.search(r'<div class="card chart">.*?</div>', base, re.S).group(0)
def tabs(on):
    return '<div class="tabs">'+''.join(f'<span class="{"on" if t==on else ""}">{t}</span>' for t in ['오늘','내역','통계','설정'])+'</div>'
bar = '<div class="bar"><span style="width:36px">메뉴</span><b>약속 시각 기록</b><i></i></div>'
def seg(items,on): return '<div class="seg">'+''.join(f'<span class="{"on" if i==on else ""}">{i}</span>' for i in items)+'</div>'
def item(l,r,c,delete=False): return f'<div class="item"><span>{l}</span><span><span class="{c}">{r}</span>'+('<span class="del">삭제</span>' if delete else '')+'</span></div>'
today = bar+'<h1>오늘</h1><div class="date">12월 1일 화요일</div>'+seg(['취침','출근'],'취침')+'''
<div class="left"><p>취침까지</p><b>2시간 10분 남았어요</b><div><span>권장 취침 01:23 · 08:23 기상 기준</span><em>적용</em></div></div>
<div class="card"><div class="row">정한 시각<span class="time">01:23</span></div>
<div class="row">실제 시각<span class="now">지금</span><span class="time">02:40</span></div></div>
<div class="btn">기록</div><div class="result"><b>77분</b><span>늦었어요</span></div>
<h2>늦은 이유</h2><div class="chips"><span class="on">폰 보기</span><span>할 일</span><span>알람 미룸</span><span>기타</span></div>'''+tabs('오늘')
hist = bar+'<h1>내역</h1><div class="date">기록 6건</div>'+seg(['전체','취침','출근'],'취침')+'<div class="card">'+''.join([
 item('01:23 → 02:40<br><small>폰 보기</small>','77분 늦음','late',True),
 item('01:23 → 01:38<br><small>할 일</small>','15분 늦음','late',True),
 item('01:23 → 02:05<br><small>폰 보기</small>','42분 늦음','late',True),
 item('01:23 → 23:40','103분 일찍','ok',True),
 item('01:23 → 01:15','8분 일찍','ok',True),
 item('01:23 → 01:53<br><small>폰 보기</small>','30분 늦음','late',True)])+'</div>'+tabs('내역')
stats = bar+'<h1>통계</h1><div class="date">최근 기록 6건</div>'+seg(['취침','출근'],'취침')+'''
<div class="card stats"><div><b>33%</b>지킨 비율</div><div><b>4번</b>늦음</div><div><b>41분</b>평균 지각</div></div>'''+chart+'''
<h2>늦은 이유</h2><div class="card"><div class="item">폰 보기<span class="meter"><u style="width:75%"></u></span><b>3번</b></div>
<div class="item">할 일<span class="meter"><u style="width:25%"></u></span><b>1번</b></div></div>'''+tabs('통계')
sett = bar+'<h1>설정</h1><h2>기본으로 정한 시각</h2><div class="card"><div class="row">취침<span class="time">01:23</span></div><div class="row">출근<span class="time">17:00</span></div></div><h2>권장 취침 계산</h2><div class="card"><div class="row">일어날 시각<span class="time">08:23</span></div><div class="row">수면 시간<span class="time">7시간</span></div></div><h2>화면</h2><div class="card"><div class="row">어두운 화면<span class="sw"></span></div></div><h2>기록</h2><div class="card"><div class="row late">기록 모두 지우기</div></div>'+tabs('설정')
menu = today+'<div class="dim"></div><div class="drawer"><h1>메뉴</h1><p>앱 소개</p><p>사용 방법</p><p>계산 기준과 한계</p><p>오픈소스 라이선스</p></div>'
html = '<!doctype html><html lang="ko"><head><meta charset="utf-8"><title>시안 2 (예시 데이터)</title><style>'+style+'</style></head><body>'+''.join(f'<div class="phone">{s}</div>' for s in [today,hist,stats,sett,menu])+'</body></html>'
open('mockup2.html','w',encoding='utf-8').write(html)
