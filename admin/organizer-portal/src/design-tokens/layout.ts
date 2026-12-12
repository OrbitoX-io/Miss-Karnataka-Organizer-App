export const SPACING = {
  sidebarWidth: '256px',
  sidebarCollapsedWidth: '76px',
  topbarHeight: '76px',
  pageMaxWidth: '1640px',
  pagePaddingDesktop: '30px 36px 44px',
  pagePaddingMobile: '20px 16px 32px',
  cardPadding: '20px',
  gridGap: '18px',
} as const;

export const RADIUS = {
  sm: '8px',
  md: '10px',
  lg: '14px',
  xl: '18px',
  pill: '9999px',
} as const;

export const SHADOWS = {
  card: '0 10px 28px rgba(48, 32, 55, 0.055)',
  cardHover: '0 14px 34px rgba(48, 32, 55, 0.09)',
  activeNav: '0 5px 16px rgba(27, 15, 36, 0.36)',
  dialog: '0 24px 80px rgba(22, 13, 30, 0.34)',
  button: '0 5px 12px rgba(40, 25, 47, 0.14)',
} as const;

export const BREAKPOINTS = {
  mobileMax: 639,
  tabletMin: 640,
  tabletMax: 1023,
  desktopMin: 1024,
  wideMin: 1440,
} as const;
