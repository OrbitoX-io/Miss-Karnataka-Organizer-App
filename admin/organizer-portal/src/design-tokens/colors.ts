import { BRAND_TOKENS } from '@mk/design-tokens';

export const PALETTE = {
  // Primary brand & sidebar surfaces
  deepPlum: '#28192F',
  deepPlumElevated: '#34213D',
  deepPlumDeep: '#21142A',
  deepPlumBorder: '#54445B',
  royalBurgundy: '#6B244C',

  // Gold & champagne accents
  champagneGold: '#D5AD6A',
  royalGold: BRAND_TOKENS.colors.royalGold, // #C9A24D
  goldLight: '#F2DFB8',
  goldPale: '#F7EFDF',
  goldText: '#8A6E3F',

  // Workspace & ink
  ivory: '#FBF9F6',
  warmSand: '#FAF7F2',
  surfaceWhite: '#FFFEFD',
  surfaceSubtle: '#F8F5F9',
  ink: '#302337',
  inkMuted: '#8B7F90',
  inkSubtle: '#A095A3',
  border: '#ECE6ED',
  borderStrong: '#DFD6E2',

  // Data & interactive accents
  amethyst: '#7955A5',
  amethystDark: '#634784',
  amethystPale: '#F1EBF7',

  // Semantic states
  emerald: '#438A6C',
  emeraldPale: '#E9F3ED',
  amber: '#986E31',
  amberPale: '#F8EFDF',
  crimson: '#AD5E5B',
  crimsonAlert: BRAND_TOKENS.colors.crimsonAlert, // #B3261E
  crimsonPale: '#F8ECEB',
} as const;

export type ToneVariant = 'violet' | 'gold' | 'green' | 'crimson' | 'neutral';
