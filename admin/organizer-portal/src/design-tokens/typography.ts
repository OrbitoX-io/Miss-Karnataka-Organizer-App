export const TYPOGRAPHY = {
  fontDisplay: 'var(--font-display), Georgia, "Times New Roman", serif',
  fontSans:
    'var(--font-sans), system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif',
  scale: {
    eyebrow: { size: '0.625rem', letterSpacing: '0.16em', weight: 700 },
    pageTitle: { size: '2rem', lineHeight: '1.15', weight: 600 },
    sectionTitle: { size: '1.25rem', lineHeight: '1.2', weight: 600 },
    metricValue: { size: '1.9375rem', lineHeight: '1.2', weight: 600 },
    body: { size: '0.875rem', lineHeight: '1.5' },
    tableHeader: { size: '0.625rem', letterSpacing: '0.09em', weight: 700 },
    tableCell: { size: '0.8125rem', lineHeight: '1.4' },
  },
} as const;
