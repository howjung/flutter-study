// 럴타임 기말 발표 슬라이드 생성: NODE_PATH=$(npm root -g) node build.js
const path = require("path");
const pptxgen = require("pptxgenjs");
const { applyTheme } = require(process.env.PPTX_SKILL + "/scripts/apply_theme.js");

const HERE = __dirname;
const ASSET = (f) => path.join(HERE, "..", "assets", f);
const DECK = (f) => path.join(HERE, f);
const OUT = path.join(HERE, "..", "lulltime-final.pptx");
const FONT = "Apple SD Gothic Neo";

// 앱과 같은 색: 어두운 바탕, 인디고 강조, 연보라 보조, 늦음은 빨강
const THEME = {
  name: "LullTime",
  headFontFace: FONT,
  bodyFontFace: FONT,
  colors: {
    dk1: "12131A", lt1: "FFFFFF", dk2: "1C1E2A", lt2: "EDEEF6",
    accent1: "8C93FF", accent2: "C9CCFF", accent3: "F07878",
    accent4: "A0A3B8", accent5: "30357A", accent6: "262A40",
    hlink: "8C93FF", folHlink: "C9CCFF",
  },
};

const pres = new pptxgen();
pres.layout = "LAYOUT_16x9"; // 10 x 5.625
pres.theme = { headFontFace: FONT, bodyFontFace: FONT };
pres.title = "럴타임 기말 발표";
pres.author = "하우정";
const C = pres.SchemeColor;

pres.defineSlideMaster({
  title: "COVER",
  background: { color: THEME.colors.dk1 },
});
pres.defineSlideMaster({
  title: "CONTENT",
  background: { color: THEME.colors.dk1 },
  objects: [
    { placeholder: { options: { name: "title", type: "title", x: 0.5, y: 0.3, w: 9, h: 0.7,
      fontSize: 28, bold: true, color: C.background2, valign: "middle", margin: 0 }, text: "" } },
  ],
  slideNumber: { x: 9.2, y: 5.2, w: 0.4, h: 0.25, fontSize: 10, color: C.accent4, align: "right" },
});

const card = (slide, name, x, y, w, h, fill = C.text2) =>
  slide.addShape(pres.shapes.ROUNDED_RECTANGLE, { x, y, w, h, rectRadius: 0.12, fill: { color: fill }, line: { type: "none" }, objectName: name });
const frame = (slide, name, x, y, w, h) =>
  slide.addShape(pres.shapes.ROUNDED_RECTANGLE, { x, y, w, h, rectRadius: 0.14, fill: { type: "none" }, line: { color: C.accent4, width: 1, transparency: 55 }, objectName: name });
const text = (slide, name, t, opts) => slide.addText(t, { isTextBox: true, objectName: name, margin: 0, color: C.background2, fontSize: 14, valign: "top", ...opts });

// 1. 표지
pres.addSection({ title: "소개" });
{
  const s = pres.addSlide({ masterName: "COVER", sectionTitle: "소개" });
  s.addImage({ path: path.join(HERE, "..", "..", "..", "web", "icons", "Icon-512.png"), x: 0.9, y: 1.25, w: 2.9, h: 2.9, objectName: "앱 아이콘", altText: "럴타임 앱 아이콘: 타이머 고리 안의 초승달과 잦아드는 막대" });
  text(s, "앱 이름", "럴타임", { x: 4.3, y: 1.3, w: 5.2, h: 1.0, fontSize: 60, bold: true, valign: "middle" });
  text(s, "부제", "LullTime · 잠잠해지는 시간", { x: 4.3, y: 2.4, w: 5.2, h: 0.45, fontSize: 20, color: C.accent2 });
  text(s, "한 줄 소개", "자기 전 '조금만 더'를 고르기 전에\n줄어들 잠을 먼저 보여 주는 앱", { x: 4.3, y: 3.05, w: 5.2, h: 0.9, fontSize: 16, color: C.accent4 });
  text(s, "발표자", "2023134035 하우정 · 앱프로그래밍기초 기말 발표", { x: 0.9, y: 4.85, w: 8.2, h: 0.35, fontSize: 12, color: C.accent4 });
  s.addNotes("학번 2023134035, 하우정입니다. 대본은 준비했고, 시연 영상도 준비했습니다.\n제 앱은 잠잠해지는 시간, 럴타임입니다.");
}

// 2. 문제·사실·가정
pres.addSection({ title: "문제" });
{
  const s = pres.addSlide({ masterName: "CONTENT", sectionTitle: "문제" });
  s.addText("누워서 '조금만 더', 정한 시각을 넘긴다", { placeholder: "title" });
  const rows = [
    ["문제", "누워서 조금만 더 보다가 정한 시각을 자주 넘김.\n기록이 없어 나아지는지 모름", C.accent3],
    ["확인한 사실", "나는 밤 2~3시까지 폰을 보다 자는 날이 많았다 (내 경험)", C.accent1],
    ["아직 모르는 것", "밀리는 시간을 미리 보면 덜 볼까?\n→ 일주일 기록의 '더 본 횟수'와 늦은 시간으로 확인", C.accent2],
  ];
  rows.forEach(([label, body, color], i) => {
    const y = 1.3 + i * 1.3;
    card(s, `${label} 카드`, 0.5, y, 5.5, 1.15);
    text(s, `${label} 제목`, label, { x: 0.75, y: y + 0.15, w: 5.0, h: 0.3, fontSize: 14, bold: true, color });
    text(s, `${label} 내용`, body, { x: 0.75, y: y + 0.5, w: 5.0, h: 0.55 });
  });
  card(s, "잠든 시각 카드", 6.3, 1.3, 3.2, 3.75, C.accent5);
  text(s, "잠든 시각", "2~3시", { x: 6.5, y: 2.15, w: 2.8, h: 1.0, fontSize: 54, bold: true, align: "center", valign: "middle" });
  text(s, "잠든 시각 설명", "내가 실제로 잠들던 시각", { x: 6.5, y: 3.25, w: 2.8, h: 0.35, fontSize: 14, color: C.accent2, align: "center" });
  text(s, "원인", "자기 전 릴스 · SNS", { x: 6.5, y: 3.65, w: 2.8, h: 0.3, fontSize: 12, color: C.accent2, align: "center" });
  s.addNotes("자기 전에 릴스를 보다 잘 시각을 넘기는 대학생이 쓰는 앱입니다.\n잘 시각을 정하고, 폰을 더 볼지 고르고, 누운 시각을 기록합니다.\n누워서 조금만 더 보다 보면 정한 시각을 자주 넘깁니다.\n얼마나 넘겼는지 기록이 없어 나아지는지 모르고, 다음 날 피곤하게 수업에 갑니다.\n저는 밤 두세 시까지 폰을 보다 자는 날이 많았고, 이건 제 경험으로 확인했습니다.\n아직 모르는 건, 밀리는 시간을 미리 보면 덜 보게 되는지입니다.\n일주일 기록에서 더 본 횟수와 늦은 시간이 줄었는지 보면 확인할 수 있습니다.");
}

// 3. 핵심 가치 + 시연 영상
pres.addSection({ title: "핵심 가치" });
{
  const s = pres.addSlide({ masterName: "CONTENT", sectionTitle: "핵심 가치" });
  s.addText("보기 전에, 줄어들 잠을 먼저 본다", { placeholder: "title" });
  const pick = [["15분", "보고 나도 32분 남아요", C.accent1], ["45분", "보고 나도 2분 남아요 · 추천", C.accent2], ["60분", "13분 늦게 자게 돼요", C.accent3]];
  pick.forEach(([m, d, color], i) => {
    const y = 1.3 + i * 0.9;
    card(s, `${m} 예시`, 0.5, y, 3.7, 0.75);
    text(s, `${m} 시간`, m, { x: 0.75, y, w: 1.0, h: 0.75, fontSize: 22, bold: true, color, valign: "middle" });
    text(s, `${m} 영향`, d, { x: 1.75, y, w: 2.35, h: 0.75, fontSize: 14, valign: "middle" });
  });
  text(s, "달라지는 점", "막연히 더 보는 대신\n줄어들 잠을 보고 고른다", { x: 0.5, y: 4.0, w: 3.7, h: 0.8, fontSize: 18, bold: true });
  text(s, "영상 안내", "오른쪽: 시연 영상 30초 (1.5배속, 타이머 5배속)", { x: 0.5, y: 4.98, w: 3.7, h: 0.3, fontSize: 11, color: C.accent4 });
  const ph = 4.25, pw = ph * 840 / 1748, py = 1.12;
  s.addImage({ path: DECK("cards.png"), x: 4.55, y: py, w: pw, h: ph, objectName: "선택지 카드 화면", altText: "오늘 화면: 잘 시각 01:30까지 47분, 15·30·45·60분 선택지와 각 선택의 영향" });
  // 가리킬 곳: 선택지 카드 네 칸
  s.addShape(pres.shapes.ROUNDED_RECTANGLE, { x: 4.55 + pw * 58 / 840, y: py + ph * 942 / 1748, w: pw * 724 / 840, h: ph * 345 / 1748, rectRadius: 0.06, fill: { type: "none" }, line: { color: C.accent1, width: 2.5 }, objectName: "선택지 강조" });
  s.addMedia({ type: "video", path: path.join(HERE, "..", "lulltime-demo.mp4"), cover: "data:image/png;base64," + require("fs").readFileSync(DECK("video-cover.png")).toString("base64"), x: 6.95, y: py, w: pw, h: ph, objectName: "시연 영상" });
  s.addNotes("핵심 기능은 15분, 30분처럼 더 볼 시간을 고르면, 보고 나서 잘 수 있는 시간을 미리 보여 주는 겁니다. (선택지 카드 가리키기)\n잘 시각을 넘지 않는 가장 긴 시간에는 추천 표시도 붙여 줍니다. (추천 표시 가리키기)\n그래서 막연히 더 보는 대신, 줄어들 잠을 보고 고르게 됩니다.\n[시연 영상 재생, 30초. 영상이 도는 동안은 말하지 않는다]");
}

// 4. AI 활용
pres.addSection({ title: "AI 활용" });
{
  const s = pres.addSlide({ masterName: "CONTENT", sectionTitle: "AI 활용" });
  s.addText("AI에게 조건을 주고, 결과는 화면으로 검토", { placeholder: "title" });
  s.addImage({ path: DECK("icon-first.png"), x: 0.5, y: 1.55, w: 1.6, h: 1.6, objectName: "AI 첫 아이콘", altText: "AI가 처음 만든 아이콘: 흰 바탕에 달과 막대, 작게 보면 와이파이 신호처럼 보임" });
  text(s, "화살표", "→", { x: 2.15, y: 2.05, w: 0.55, h: 0.6, fontSize: 28, bold: true, color: C.accent1, align: "center", valign: "middle" });
  s.addImage({ path: path.join(HERE, "..", "..", "..", "web", "icons", "Icon-512.png"), x: 2.75, y: 1.55, w: 1.6, h: 1.6, objectName: "최종 아이콘", altText: "최종 아이콘: 타이머 고리 안의 초승달과 잦아드는 막대" });
  text(s, "첫 아이콘 설명", "AI 첫 시안\n작게 보니 와이파이 같음", { x: 0.5, y: 3.3, w: 1.6, h: 0.6, fontSize: 12, color: C.accent4, align: "center" });
  text(s, "최종 아이콘 설명", "최종\n타이머 고리 + 달", { x: 2.75, y: 3.3, w: 1.6, h: 0.6, fontSize: 12, color: C.accent2, align: "center" });
  const rows = [
    ["요청", "어두운 화면으로, 글자 대비 4.5:1 이상"],
    ["자료", "PRD의 완료 기준 → 그대로 자동 테스트로"],
    ["규칙", "AGENTS.md: PRD가 이해될 때까지 먼저 질문"],
    ["순서", "문서 수정 → 구현 → 테스트 → 화면 확인"],
  ];
  rows.forEach(([label, body], i) => {
    const y = 1.2 + i * 0.97;
    card(s, `${label} 카드`, 4.75, y, 4.75, 0.82);
    text(s, `${label} 제목`, label, { x: 4.95, y, w: 0.8, h: 0.82, fontSize: 14, bold: true, color: C.accent1, valign: "middle" });
    text(s, `${label} 내용`, body, { x: 5.75, y, w: 3.6, h: 0.82, fontSize: 14, valign: "middle" });
  });
  s.addNotes("AI에게 화면을 어둡게 바꿔 달라고 하면서, 글자 대비 4.5 대 1 이상을 조건으로 줬습니다.\nAI가 처음 만든 아이콘은 작게 보니 와이파이처럼 보여서, 타이머 고리와 달로 고쳤습니다. (아이콘 가리키기)\nAI에게는 제 요구사항 문서를 줬고, 거기 적힌 완료 기준대로 자동 테스트를 만들게 했습니다.\nAGENTS.md에는 PRD를 받으면 이해될 때까지 먼저 질문하라는 규칙을 적었고, 그 질문에 답하면서 범위를 취침 하나로 좁혔습니다.\n작업은 문서 수정, 구현, 테스트, 화면 확인 순서로 했고, 화면 확인에서 다음 문제를 찾았습니다.");
}

// 5. 개발 과정과 목표 달성
pres.addSection({ title: "과정과 목표" });
{
  const s = pres.addSlide({ masterName: "CONTENT", sectionTitle: "과정과 목표" });
  s.addText("기록 뒤 화면을 고쳐, 기록이 그대로 남게", { placeholder: "title" });
  const ph = 3.55, py = 1.15;
  const bw = ph * 840 / 1748, aw = bw;
  s.addImage({ path: DECK("before.png"), x: 0.5, y: py, w: bw, h: ph, objectName: "고치기 전 화면", altText: "고치기 전: 기록을 마친 뒤에도 선택지와 이제 잘게요 버튼이 남아 있는 밝은 화면" });
  s.addImage({ path: DECK("after.png"), x: 2.55, y: py, w: aw, h: ph, objectName: "고친 뒤 화면", altText: "고친 뒤: 기록을 마치면 결과와 내일 목표만 보이는 어두운 화면" });
  text(s, "전 라벨", "고치기 전", { x: 0.5, y: 4.82, w: bw, h: 0.3, fontSize: 12, bold: true, color: C.accent3, align: "center" });
  text(s, "후 라벨", "고친 뒤", { x: 2.55, y: 4.82, w: aw, h: 0.3, fontSize: 12, bold: true, color: C.accent1, align: "center" });

  card(s, "문제 카드", 4.6, 1.15, 4.9, 1.2);
  text(s, "문제 제목", "문제", { x: 4.8, y: 1.27, w: 4.5, h: 0.3, bold: true, color: C.accent3 });
  text(s, "문제 내용", "기록한 뒤에도 고르기·버튼이 남아,\n잘 시각을 바꾸면 기록이 9시간 24분 늦게로 바뀜", { x: 4.8, y: 1.6, w: 4.5, h: 0.65 });
  card(s, "수정 카드", 4.6, 2.5, 4.9, 0.95);
  text(s, "수정 제목", "고친 것", { x: 4.8, y: 2.62, w: 4.5, h: 0.3, bold: true, color: C.accent1 });
  text(s, "수정 내용", "기록 뒤엔 고르기와 버튼을 숨김 → 기록 그대로", { x: 4.8, y: 2.95, w: 4.5, h: 0.4 });
  card(s, "목표 카드", 4.6, 3.6, 4.9, 1.55, C.accent5);
  text(s, "목표 제목", "목표 확인: 늦은 시간이 분 단위로 맞게 남는가", { x: 4.8, y: 3.72, w: 4.5, h: 0.3, bold: true, color: C.accent2 });
  text(s, "목표 입력", "잘 시각 01:30 · 00:45에 30분 · 01:45 기록", { x: 4.8, y: 4.07, w: 4.5, h: 0.3 });
  text(s, "목표 결과", "→ '15분 늦게 잤어요' 정확히 남음", { x: 4.8, y: 4.4, w: 4.5, h: 0.3, bold: true });
  text(s, "테스트", "자동 테스트 75개 통과", { x: 4.8, y: 4.77, w: 4.5, h: 0.25, fontSize: 11, color: C.accent2 });
  s.addNotes("처음엔 기록한 뒤에도 잘 시각을 다시 바꿀 수 있었고, 그러면 저장한 기록이 9시간 24분 늦게로 바뀌었습니다. (전 화면 가리키기)\n그래서 기록 뒤에는 고르기와 버튼을 숨겼고, 이제 같은 상황에서도 기록이 그대로입니다. (후 화면 가리키기)\n목표는 밀리는 시간을 보고 고르고, 누운 시각을 남기는 것이었고, 늦은 시간이 분 단위로 맞게 남으면 달성으로 봤습니다.\n잘 시각 새벽 1시 반, 12시 45분에 30분을 보고 1시 45분에 기록하는 입력을 테스트로 넣었고, 15분 늦게 잤다고 정확히 남았습니다.\n감사합니다.");
}

(async () => {
  await pres.writeFile({ fileName: OUT });
  await applyTheme(OUT, THEME);
  console.log("wrote", OUT);
})();
