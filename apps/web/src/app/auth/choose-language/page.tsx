"use client";

import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { AuthGuard } from "@/components/auth-guard";
import { Button } from "@/components/ui/button";
import { updateMe } from "@/lib/api/auth";
import { normalizeLiveLang, type LiveLang } from "@/lib/live-languages";
import { useAuthStore } from "@/lib/stores";
import { Check } from "lucide-react";

const OPTIONS: Array<{ code: LiveLang; title: string; subtitle: string }> = [
  { code: "en", title: "English", subtitle: "EN" },
  { code: "es", title: "Spanish", subtitle: "ES" },
  { code: "fr", title: "French", subtitle: "FR" },
  { code: "zh", title: "Mandarin", subtitle: "ZH" },
];

export default function ChooseLanguagePage() {
  return (
    <AuthGuard>
      <ChooseLanguageContent />
    </AuthGuard>
  );
}

function ChooseLanguageContent() {
  const router = useRouter();
  const user = useAuthStore((s) => s.user);
  const setUser = useAuthStore((s) => s.setUser);
  const [selected, setSelected] = useState<LiveLang | null>(null);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");

  useEffect(() => {
    const existing = normalizeLiveLang(user?.language);
    if (existing) {
      setSelected(existing);
      return;
    }
    const device = normalizeLiveLang(typeof navigator !== "undefined" ? navigator.language : "");
    if (device) setSelected(device);
  }, [user?.language]);

  async function handleContinue() {
    if (!selected || saving) return;
    setSaving(true);
    setError("");
    try {
      const updated = await updateMe({ language: selected });
      setUser({ ...updated, language: normalizeLiveLang(updated.language) || selected });
      router.replace("/home");
    } catch (err) {
      setError((err as Error).message || "Could not save your language. Try again.");
      setSaving(false);
    }
  }

  return (
    <div className="flex min-h-dvh flex-col items-center justify-center px-6 animate-fade-in">
      <div className="w-full max-w-sm">
        <h1 className="font-display text-3xl font-semibold">Choose your primary language</h1>
        <p className="mt-3 text-sm text-muted">
          Used for live AI captions and voice translation when you host or watch streams. You can change this anytime in Settings.
        </p>

        <div className="mt-8 flex flex-col gap-3" role="radiogroup" aria-label="Primary language">
          {OPTIONS.map((opt) => {
            const isSelected = selected === opt.code;
            return (
              <button
                key={opt.code}
                type="button"
                role="radio"
                aria-checked={isSelected}
                disabled={saving}
                onClick={() => setSelected(opt.code)}
                className={`flex items-center justify-between rounded-2xl border px-5 py-4 text-left transition active:scale-[0.99] ${
                  isSelected
                    ? "border-brand-purple bg-brand-purple/10 text-brand-purple"
                    : "border-border bg-surface/80 text-foreground hover:border-brand-purple/40"
                }`}
              >
                <span>
                  <span className="block text-base font-semibold">{opt.title}</span>
                  <span className="block text-xs text-muted">{opt.subtitle}</span>
                </span>
                {isSelected ? <Check className="h-5 w-5" /> : null}
              </button>
            );
          })}
        </div>

        {error ? <p className="mt-4 text-sm text-red-400">{error}</p> : null}

        <Button
          size="lg"
          className="mt-8 w-full"
          disabled={!selected || saving}
          onClick={() => void handleContinue()}
        >
          {saving ? "Saving…" : "Continue"}
        </Button>
      </div>
    </div>
  );
}
