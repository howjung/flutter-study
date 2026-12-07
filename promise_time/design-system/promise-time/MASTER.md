# Design System Master File

> **LOGIC:** When building a specific page, first check `design-system/pages/[page-name].md`.
> If that file exists, its rules **override** this Master file.
> If not, strictly follow the rules below.

---

**Project:** Promise Time
**Generated:** 2026-12-07 02:21:11
**Category:** Sleep Tracker
**Design Dials:** Variance 3/10 (Centered / Minimal) | Motion 3/10 (Subtle) | Density 3/10 (Spacious)

---

## 프로젝트 조정 (promise_time) — 아래 Global Rules보다 우선

> ui-ux-pro-max 검색 결과(스타일: Minimalism & Swiss, 색: Sleep Tracker 팔레트)를 그대로 쓰되,
> PRD 규칙에 맞지 않는 부분만 고친다. v28부터 **어두운 화면**(데이터베이스 추천과 같은 방향). 색 값은 같은 계열에서 대비를 맞춰 조정한 값이다.

### 고정 규칙 (PRD)
- **어두운 화면만** (PRD v28). 순검정·순백 대신 다크 그레이 + 남색 기운, 본문은 살짝 회색 글자
- **아이콘·이모지 없음.** 글자·색·도형(막대, 칸)으로만 구분하고, 색만으로 구분하지 않는다 (글자도 함께)
- 한글 화면이므로 Inter 대신 **기기 기본 한글 글꼴**을 쓴다 (글꼴 패키지를 더하지 않음, 웹은 Noto Sans KR로 대체)

### 색 토큰 (어두운 화면, `lib/theme.dart`의 `AppColors`)
| 역할 | 값 | 쓰는 곳 | 카드 바탕(#1C1E26) 대비 |
|------|-----|---------|-------------|
| primary (밤 인디고) | `#8C93FF` | 주 버튼, 고른 탭, 지킴, 추천 | 6.1:1 |
| onPrimary | `#14152B` | 주 버튼 글자 | 버튼 위 6.6:1 |
| primaryContainer | `#272A4F` | 고른 칩 배경, 단계 번호 | — |
| onPrimaryContainer | `#C9CCFF` | 위 배경의 글자 | 8.9:1 |
| night (밤 카드) | `#252850` | 오늘 탭 "남은 시간" 카드, 통계 결론 | 글자 11.5:1 |
| accent (꿈 보라) | `#B79CFF` | 기록 완료의 "잘 자요" 한 곳만 | 7.3:1 |
| late (늦음) | `#F87171` | 늦음 글자·막대, 넘치는 선택지 | 6.0:1 |
| lateContainer | `#3A1D24` | 늦음 칸 (테두리 `#5C2A33`) | 늦음 글자 5.5:1 |
| background | `#121318` | 화면 바탕 (순검정 금지) | — |
| surface (card) | `#1C1E26` | 카드, 시트, 탭 막대 | — |
| border | `#2E3140` | 카드 테두리 1px (그림자 대신) | — |
| foreground | `#E6E8F0` | 본문 (순백 금지) | 13.6:1 |
| muted | `#A4A9B8` | 부제, 설명 | 7.1:1 |
| subtle | `#8B91A3` | 고르지 않은 탭, 비활성 | 5.3:1 |

### 글자 크기 (Flutter `TextTheme`)
| 이름 | 크기/굵기 | 쓰는 곳 |
|------|-----------|---------|
| displaySmall | 36 / 800, 자간 -0.5 | 남은 시간 |
| headlineMedium | 28 / 800 | 화면 제목, 큰 결과 |
| titleMedium | 17 / 700 | 섹션 제목 |
| bodyLarge | 16 / 400, 줄 1.5 | 본문 |
| bodyMedium | 15 / 400, 줄 1.45 | 설명 |
| bodySmall | 13 / 500 | 보조 정보 (12 미만 금지) |

### 여백·모양
- 여백 단위: 4 · 8 · 12 · 16 · 24 · 32 (화면 좌우 20, 카드 안 20, 카드 사이 12, 구역 사이 24)
- 둥글기: 카드 16, 큰 카드 24, 버튼 14, 칩 끝까지 둥글게
- 그림자 없음. 카드는 카드 바탕 + 1px 테두리
- 누르는 곳은 최소 48 높이

### 움직임
- 화면 전환 220ms 페이드 + 2% 위로, 누름 100ms 0.96배, 탭 막대 200ms
- 기기에서 "동작 줄이기"를 켜면 전환을 끈다 (`MediaQuery.disableAnimations`)

---

## Global Rules

### Color Palette

| Role | Hex | CSS Variable |
|------|-----|--------------|
| Primary | `#4338CA` | `--color-primary` |
| On Primary | `#FFFFFF` | `--color-on-primary` |
| Secondary | `#6366F1` | `--color-secondary` |
| On Secondary | `#000000` | `--color-on-secondary` |
| Accent/CTA | `#7C3AED` | `--color-accent` |
| On Accent/CTA | `#FFFFFF` | `--color-on-accent` |
| Background | `#0F172A` | `--color-background` |
| Foreground | `#FFFFFF` | `--color-foreground` |
| Card | `#192134` | `--color-card` |
| Card Foreground | `#FFFFFF` | `--color-card-foreground` |
| Muted | `#131936` | `--color-muted` |
| Muted Foreground | `#94A3B8` | `--color-muted-foreground` |
| Border | `rgba(255,255,255,0.08)` | `--color-border` |
| Destructive | `#DC2626` | `--color-destructive` |
| On Destructive | `#FFFFFF` | `--color-on-destructive` |
| Ring | `#FFFFFF` | `--color-ring` |

**Color Notes:** Night indigo + dream violet on dark

### Typography

- **Heading Font:** Inter
- **Body Font:** Inter
- **Mood:** dark, cinematic, technical, precision, clean, premium, developer, professional, high-end utility
- **Google Fonts:** [Inter + Inter](https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&display=swap)

**CSS Import:**
```css
@import url('https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&display=swap');
```

### Spacing Variables

*Density: 3/10 — Spacious*

| Token | Value | Usage |
|-------|-------|-------|
| `--space-xs` | `4px` / `0.25rem` | Tight gaps |
| `--space-sm` | `8px` / `0.5rem` | Icon gaps, inline spacing |
| `--space-md` | `24px` / `1.5rem` | Standard padding |
| `--space-lg` | `32px` / `2rem` | Section padding |
| `--space-xl` | `48px` / `3rem` | Large gaps |
| `--space-2xl` | `64px` / `4rem` | Section margins |
| `--space-3xl` | `96px` / `6rem` | Hero padding |

### Shadow Depths

| Level | Value | Usage |
|-------|-------|-------|
| `--shadow-sm` | `0 1px 2px rgba(0,0,0,0.05)` | Subtle lift |
| `--shadow-md` | `0 4px 6px rgba(0,0,0,0.1)` | Cards, buttons |
| `--shadow-lg` | `0 10px 15px rgba(0,0,0,0.1)` | Modals, dropdowns |
| `--shadow-xl` | `0 20px 25px rgba(0,0,0,0.15)` | Hero images, featured cards |

---

## Component Specs

### Buttons

```css
/* Primary Button */
.btn-primary {
  background: #7C3AED;
  color: #FFFFFF;
  padding: 12px 24px;
  border-radius: 8px;
  font-weight: 600;
  transition: all 200ms ease;
  cursor: pointer;
}

.btn-primary:hover {
  opacity: 0.9;
  transform: translateY(-1px);
}

/* Secondary Button */
.btn-secondary {
  background: transparent;
  color: #FFFFFF;
  border: 2px solid #4338CA;
  padding: 12px 24px;
  border-radius: 8px;
  font-weight: 600;
  transition: all 200ms ease;
  cursor: pointer;
}
```

### Cards

```css
.card {
  background: #0F172A;
  border-radius: 12px;
  padding: 24px;
  box-shadow: var(--shadow-md);
  transition: all 200ms ease;
  cursor: pointer;
}

.card:hover {
  box-shadow: var(--shadow-lg);
  transform: translateY(-2px);
}
```

### Inputs

```css
.input {
  padding: 12px 16px;
  border: 1px solid #E2E8F0;
  border-radius: 8px;
  font-size: 16px;
  transition: border-color 200ms ease;
}

.input:focus {
  border-color: #4338CA;
  outline: none;
  box-shadow: 0 0 0 3px #4338CA20;
}
```

### Modals

```css
.modal-overlay {
  background: rgba(0, 0, 0, 0.5);
  backdrop-filter: blur(4px);
}

.modal {
  background: white;
  border-radius: 16px;
  padding: 32px;
  box-shadow: var(--shadow-xl);
  max-width: 500px;
  width: 90%;
}
```

---

## Style Guidelines

**Style:** Minimalism & Swiss Style

**Keywords:** Clean, simple, spacious, functional, white space, high contrast, geometric, sans-serif, grid-based, essential

**Best For:** Enterprise apps, dashboards, documentation sites, SaaS platforms, professional tools

**Key Effects:** Subtle hover (200-250ms), smooth transitions, sharp shadows if any, clear type hierarchy, fast loading

### Page Pattern

**Pattern Name:** Hero + Testimonials + CTA

- **Conversion Strategy:** Social proof before CTA. Use a concise set of verified testimonials with photo, name, and role. CTA after social proof. Provide previous/next and pause controls; stop rotation on focus, hover, and reduced motion; announce slide position. Previous/next buttons and keyboard controls must expose every slide without dragging.
- **CTA Placement:** Hero (sticky) + Post-testimonials
- **Section Order:** Hero > Problem statement > Solution overview > Testimonials carousel > CTA

---

## Motion

**Scroll Reveal** (Subtle) — Trigger: scroll (viewport enter) | Duration: 300-400ms | Easing: `power1.out`

```js
gsap.from(el, { opacity: 0, y: 12, duration: 0.35, ease: 'power1.out', scrollTrigger: { trigger: el, start: 'top 90%', toggleActions: 'play none none reverse' } });
```

**Framework notes:** Requires the ScrollTrigger plugin registered once via gsap.registerPlugin(ScrollTrigger); Use matchMedia('(prefers-reduced-motion: reduce)') to skip non-essential motion and render the final state immediately

- ✅ Keep the y offset small (8-16px) so it reads as a fade, not a slide
- ❌ Don't reveal below-the-fold content needed for SEO/crawlers as invisible-by-default without a no-JS fallback
- ⚡ toggleActions 'play none none reverse' avoids re-triggering on every scroll direction change

---

## Anti-Patterns (Do NOT Use)

- ❌ Pure white backgrounds

### Additional Forbidden Patterns

- ❌ **Emojis as icons** — Use SVG icons (Heroicons, Lucide, Simple Icons)
- ❌ **Missing cursor:pointer** — All clickable elements must have cursor:pointer
- ❌ **Layout-shifting hovers** — Avoid scale transforms that shift layout
- ❌ **Low contrast text** — Maintain 4.5:1 minimum contrast ratio
- ❌ **Instant state changes** — Always use transitions (150-300ms)
- ❌ **Invisible focus states** — Focus states must be visible for a11y

---

## Pre-Delivery Checklist

Before delivering any UI code, verify:

- [ ] No emojis used as icons (use SVG instead)
- [ ] All icons from consistent icon set (Heroicons/Lucide)
- [ ] `cursor-pointer` on all clickable elements
- [ ] Hover states with smooth transitions (150-300ms)
- [ ] Light mode: text contrast 4.5:1 minimum
- [ ] Focus states visible for keyboard navigation
- [ ] `prefers-reduced-motion` respected
- [ ] Responsive: 375px, 768px, 1024px, 1440px
- [ ] No content hidden behind fixed navbars
- [ ] No horizontal scroll on mobile
