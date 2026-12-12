export const MOTION = {
  easeEditorial: [0.22, 1, 0.36, 1] as const,
  durations: {
    fast: 0.16,
    normal: 0.24,
    page: 0.28,
  },
  pageEntrance: {
    initial: { opacity: 0, y: 8 },
    animate: { opacity: 1, y: 0 },
    transition: { duration: 0.24, ease: [0.22, 1, 0.36, 1] as const },
  },
  dialogPanel: {
    initial: { opacity: 0, scale: 0.97, y: 6 },
    animate: { opacity: 1, scale: 1, y: 0 },
    exit: { opacity: 0, scale: 0.98, y: 4 },
    transition: { duration: 0.18, ease: [0.22, 1, 0.36, 1] as const },
  },
} as const;
