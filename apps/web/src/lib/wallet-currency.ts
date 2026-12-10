export type WalletDisplayCurrency = "NGN" | "USD";

const STORAGE_KEY = "xlive_wallet_display_currency";
export const FIXED_USD_TO_NGN_RATE = 1500;

export function readWalletCurrency(): WalletDisplayCurrency {
  if (typeof window === "undefined") return "NGN";
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (raw === "USD" || raw === "NGN") return raw;
  } catch {
  }
  return "NGN";
}

export function writeWalletCurrency(currency: WalletDisplayCurrency) {
  if (typeof window === "undefined") return;
  try {
    localStorage.setItem(STORAGE_KEY, currency);
  } catch {
  }
}

export async function fetchUsdToNgnRate(): Promise<number> {
  return FIXED_USD_TO_NGN_RATE;
}

export function formatWalletMoney(amountUsd: number, currency: WalletDisplayCurrency, usdToNgn: number) {
  if (currency === "USD") {
    return `$${amountUsd.toLocaleString(undefined, { minimumFractionDigits: amountUsd % 1 === 0 ? 0 : 2, maximumFractionDigits: 2 })}`;
  }
  const naira = Math.round(amountUsd * usdToNgn);
  return `₦${naira.toLocaleString()}`;
}

export function ngnToUsd(amountNgn: number, usdToNgn: number) {
  if (!usdToNgn || usdToNgn <= 0) return 0;
  return amountNgn / usdToNgn;
}
