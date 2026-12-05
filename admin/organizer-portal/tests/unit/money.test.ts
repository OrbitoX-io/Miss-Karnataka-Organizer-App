import { describe, expect, it } from 'vitest';
import {
  calculateFeeBreakdown,
  formatPaiseToRupeeInput,
  parseRupeesToPaise
} from '../../src/lib/money';

describe('money utilities', () => {
  it('parses decimal INR strings to exact integer paise without floating-point drift', () => {
    expect(parseRupeesToPaise('0')).toBe(0);
    expect(parseRupeesToPaise('1499')).toBe(149900);
    expect(parseRupeesToPaise('2500.5')).toBe(250050);
    expect(parseRupeesToPaise('1,999.99')).toBe(199999);
    expect(() => parseRupeesToPaise('-10')).toThrow();
    expect(() => parseRupeesToPaise('10.123')).toThrow();
    expect(() => parseRupeesToPaise('abc')).toThrow();
  });

  it('calculates GST_18_EXCLUSIVE, GST_18_INCLUSIVE, EXEMPT, and CUSTOM cleanly', () => {
    expect(
      calculateFeeBreakdown({ mode: 'GST_18_EXCLUSIVE', amountRupees: '2500' })
    ).toEqual({
      baseAmountPaise: 250000,
      taxAmountPaise: 45000,
      totalAmountPaise: 295000
    });

    const inclusive = calculateFeeBreakdown({
      mode: 'GST_18_INCLUSIVE',
      amountRupees: '1180'
    });
    expect(inclusive).toEqual({
      baseAmountPaise: 100000,
      taxAmountPaise: 18000,
      totalAmountPaise: 118000
    });
    expect(inclusive.baseAmountPaise + inclusive.taxAmountPaise).toBe(
      inclusive.totalAmountPaise
    );

    expect(
      calculateFeeBreakdown({ mode: 'EXEMPT', amountRupees: '1500.25' })
    ).toEqual({
      baseAmountPaise: 150025,
      taxAmountPaise: 0,
      totalAmountPaise: 150025
    });

    expect(
      calculateFeeBreakdown({
        mode: 'CUSTOM',
        amountRupees: '2000',
        customTaxRupees: '123.45'
      })
    ).toEqual({
      baseAmountPaise: 200000,
      taxAmountPaise: 12345,
      totalAmountPaise: 212345
    });
  });

  it('formats integer paise cleanly back to rupee input strings', () => {
    expect(formatPaiseToRupeeInput(250000)).toBe('2500');
    expect(formatPaiseToRupeeInput(295050)).toBe('2950.50');
    expect(formatPaiseToRupeeInput(295005)).toBe('2950.05');
  });
});
