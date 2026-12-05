export type GstFeeMode =
  | 'GST_18_EXCLUSIVE'
  | 'GST_18_INCLUSIVE'
  | 'EXEMPT'
  | 'CUSTOM';

export interface FeeBreakdown {
  baseAmountPaise: number;
  taxAmountPaise: number;
  totalAmountPaise: number;
}

const RUPEE_INPUT_REGEX = /^\d+(?:\.\d{1,2})?$/;

/**
 * Parses a decimal INR string (e.g. "1500" or "1500.50") into integer paise
 * using string arithmetic to avoid IEEE-754 floating-point drift.
 */
export function parseRupeesToPaise(input: string | number): number {
  const normalized = String(input).trim().replace(/,/g, '');
  if (!normalized || !RUPEE_INPUT_REGEX.test(normalized)) {
    throw new Error(
      'Enter a valid non-negative INR amount with at most 2 decimal places.'
    );
  }

  const [wholePart, fractionalPart = ''] = normalized.split('.');
  const paiseFromWhole = Number(wholePart) * 100;
  const paiseFromFraction = Number(fractionalPart.padEnd(2, '0'));
  const total = paiseFromWhole + paiseFromFraction;

  if (!Number.isSafeInteger(total) || total < 0) {
    throw new Error('Amount is out of supported range.');
  }

  return total;
}

/**
 * Formats integer paise into a clean decimal rupee string suitable for form inputs.
 */
export function formatPaiseToRupeeInput(paise: number): string {
  if (!Number.isFinite(paise) || paise < 0) {
    return '0';
  }
  const rounded = Math.round(paise);
  const whole = Math.floor(rounded / 100);
  const fraction = rounded % 100;
  if (fraction === 0) {
    return String(whole);
  }
  return `${whole}.${String(fraction).padStart(2, '0')}`;
}

/**
 * Computes integer paise base, tax, and total from an INR input string and GST mode.
 * Matches backend persistence: totalAmountPaise = baseAmountPaise + taxAmountPaise.
 */
export function calculateFeeBreakdown(params: {
  mode: GstFeeMode;
  amountRupees: string;
  customTaxRupees?: string;
}): FeeBreakdown {
  const primaryPaise = parseRupeesToPaise(params.amountRupees);

  switch (params.mode) {
    case 'EXEMPT': {
      return {
        baseAmountPaise: primaryPaise,
        taxAmountPaise: 0,
        totalAmountPaise: primaryPaise
      };
    }
    case 'GST_18_EXCLUSIVE': {
      const taxAmountPaise = Math.round((primaryPaise * 18) / 100);
      return {
        baseAmountPaise: primaryPaise,
        taxAmountPaise,
        totalAmountPaise: primaryPaise + taxAmountPaise
      };
    }
    case 'GST_18_INCLUSIVE': {
      const baseAmountPaise = Math.round((primaryPaise * 100) / 118);
      const taxAmountPaise = primaryPaise - baseAmountPaise;
      return {
        baseAmountPaise,
        taxAmountPaise,
        totalAmountPaise: primaryPaise
      };
    }
    case 'CUSTOM': {
      const taxAmountPaise =
        params.customTaxRupees && params.customTaxRupees.trim() !== ''
          ? parseRupeesToPaise(params.customTaxRupees)
          : 0;
      return {
        baseAmountPaise: primaryPaise,
        taxAmountPaise,
        totalAmountPaise: primaryPaise + taxAmountPaise
      };
    }
  }
}
