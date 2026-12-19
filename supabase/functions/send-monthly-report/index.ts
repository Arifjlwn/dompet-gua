// @ts-nocheck
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

const WIB_OFFSET_MS = 7 * 60 * 60 * 1000;
const BULAN_ID = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];
const BULAN_SHORT_ID = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];
const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const MAX_REPORT_RECIPIENTS = 3;

interface WalletRow {
  id: string;
  name?: string;
  wallet_type?: string;
  balance?: number;
  is_archived?: boolean;
}

interface TxRow {
  id?: string;
  wallet_id?: string;
  type: string;
  amount: number;
  note?: string;
  created_at: string;
}

interface ScheduleRow {
  id?: string;
  contract_id?: string;
  installment_no?: number;
  amount_due?: number;
  due_date?: string;
  status?: string;
  installment_contracts?: {
    title?: string;
    total_tenor?: number;
  } | null;
}

function escapeHtml(text: string): string {
  return text
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

function formatIdr(amount: number): string {
  const sign = amount < 0 ? '-' : '';
  return sign + 'Rp ' + Math.round(Math.abs(amount)).toLocaleString('id-ID');
}

function toWibPseudoDate(date: Date): Date {
  return new Date(date.getTime() + WIB_OFFSET_MS);
}

function formatWibDateShort(date: Date): string {
  const w = toWibPseudoDate(date);
  const dd = String(w.getUTCDate()).padStart(2, '0');
  const mmm = BULAN_SHORT_ID[w.getUTCMonth()];
  return `${dd} ${mmm}`;
}

function formatWibDateFull(date: Date): string {
  const w = toWibPseudoDate(date);
  const dd = String(w.getUTCDate()).padStart(2, '0');
  const mmmm = BULAN_ID[w.getUTCMonth()];
  const yyyy = w.getUTCFullYear();
  return `${dd} ${mmmm} ${yyyy}`;
}

function makeWibMidnightUtc(year: number, monthIndex0: number, day: number): Date {
  const lastDay = new Date(Date.UTC(year, monthIndex0 + 1, 0)).getUTCDate();
  const clampedDay = Math.min(Math.max(1, day), lastDay);
  return new Date(Date.UTC(year, monthIndex0, clampedDay) - WIB_OFFSET_MS);
}

function getCycleWib(payday: number, monthOffset = 0): { start: Date; end: Date; displayEnd: Date } {
  const wNow = toWibPseudoDate(new Date());
  const year = wNow.getUTCFullYear();
  const month0 = wNow.getUTCMonth();
  const day = wNow.getUTCDate();

  const safePayday = Math.min(Math.max(1, Math.round(payday || 28)), 31);
  const baseMonth0 = day >= safePayday ? month0 : month0 - 1;
  const startMonth0 = baseMonth0 + monthOffset;

  const start = makeWibMidnightUtc(year, startMonth0, safePayday);
  const end = makeWibMidnightUtc(year, startMonth0 + 1, safePayday);
  const displayEnd = new Date(end.getTime() - 24 * 60 * 60 * 1000);
  return { start, end, displayEnd };
}

function parseCategoryFromTx(t: TxRow): string {
  const note = (t.note ?? '').trim();
  const bracketMatch = note.match(/^\[([^\]]+)\]/);
  const rawCat = bracketMatch ? bracketMatch[1].trim() : 'Lainnya';
  return rawCat.replace(/\s*•\s*\d+x$/i, '').trim() || 'Lainnya';
}

function formatDeltaBadge(current: number, previous: number, invertGood = false): string {
  if (previous <= 0 && current <= 0) {
    return `<span style="color:#94A3B8;font-size:11px;">• 0% vs siklus lalu</span>`;
  }
  if (previous <= 0) {
    return `<span style="color:#38BDF8;font-size:11px;">• Siklus berjalan</span>`;
  }
  const pct = ((current - previous) / previous) * 100;
  const isUp = pct >= 0;
  const isGood = invertGood ? !isUp : isUp;
  const color = Math.abs(pct) < 1 ? '#94A3B8' : isGood ? '#10B981' : '#F87171';
  const arrow = isUp ? '▲' : '▼';
  return `<span style="color:${color};font-size:11px;font-weight:700;">${arrow} ${Math.abs(pct).toFixed(1)}% vs siklus lalu</span>`;
}

function buildReportHtml(params: {
  cycleLabel: string;
  generatedDateLabel: string;
  daysLeftInCycle: number;
  cashBalance: number;
  creditLimit: number;
  mainIncome: number;
  sideIncome: number;
  totalIncome: number;
  totalExpense: number;
  prevTotalIncome: number;
  prevTotalExpense: number;
  totalUnpaidDebt: number;
  dueNext30Days: number;
  dailyBurnRate: number;
  cashRunwayDays: number;
  savingsRate: number;
  healthScore: number;
  healthLabel: string;
  healthColor: string;
  allocations: Array<{ label: string; amount: number; pct: number }>;
  cashWallets: Array<{ name: string; balance: number; sharePct: number }>;
  creditWallets: Array<{ name: string; balance: number }>;
  topCategories: Array<{ name: string; amount: number; count: number; ratioPct: number }>;
  upcomingBills: Array<{ title: string; tenorLabel: string; dueLabel: string; amount: number }>;
  recentTxs: Array<{ note: string; walletName: string; amount: number; type: string; dateLabel: string }>;
  insights: string[];
}): string {
  const net = params.totalIncome - params.totalExpense;
  const prevNet = params.prevTotalIncome - params.prevTotalExpense;
  const netColor = net >= 0 ? '#10B981' : '#F87171';

  const expenseBarPct = params.totalIncome > 0
    ? Math.min(100, Math.max(0, Math.round((params.totalExpense / params.totalIncome) * 100)))
    : params.totalExpense > 0 ? 100 : 0;
  const savingsBarPct = Math.max(0, 100 - expenseBarPct);

  const catRows = params.topCategories.length > 0
    ? params.topCategories.map((item) => `
      <div style="margin-bottom:12px;">
        <table width="100%" cellpadding="0" cellspacing="0" style="margin-bottom:4px;">
          <tr>
            <td style="color:#E2E8F0;font-size:12.5px;font-weight:700;">
              ${escapeHtml(item.name)} <span style="color:#64748B;font-weight:500;font-size:11px;">(${item.count}x)</span>
            </td>
            <td style="text-align:right;color:#F87171;font-size:12.5px;font-weight:800;">
              ${formatIdr(item.amount)} <span style="color:#94A3B8;font-weight:600;font-size:11px;">(${item.ratioPct.toFixed(0)}%)</span>
            </td>
          </tr>
        </table>
        <table width="100%" cellpadding="0" cellspacing="0" style="background:#0B1120;border-radius:99px;height:6px;overflow:hidden;">
          <tr>
            <td style="width:${Math.max(4, Math.round(item.ratioPct))}%;background:linear-gradient(90deg,#F97316,#EF4444);height:6px;border-radius:99px;"></td>
            <td></td>
          </tr>
        </table>
      </div>
    `).join('')
    : `<div style="color:#94A3B8;font-size:12.5px;padding:6px 0;">Belum ada pengeluaran pada siklus ini.</div>`;

  const allocBadges = params.allocations.length > 0
    ? params.allocations.map((a) => `
      <div style="display:inline-block;background:#0F172A;border:1px solid #1E293B;border-radius:10px;padding:6px 10px;margin:0 6px 6px 0;">
        <span style="color:#94A3B8;font-size:10.5px;font-weight:600;">${escapeHtml(a.label)} (${a.pct.toFixed(0)}%): </span>
        <span style="color:#E2E8F0;font-size:11px;font-weight:800;">${formatIdr(a.amount)}</span>
      </div>
    `).join('')
    : '';

  const walletRows = params.cashWallets.length > 0
    ? params.cashWallets.map((w) => `
      <tr>
        <td style="padding:8px 0;border-bottom:1px solid #1E293B;color:#E2E8F0;font-size:12.5px;font-weight:600;">
          ${escapeHtml(w.name)}
          <span style="color:#64748B;font-size:11px;font-weight:500;"> (${w.sharePct.toFixed(0)}%)</span>
        </td>
        <td style="padding:8px 0;border-bottom:1px solid #1E293B;text-align:right;color:#2DD4BF;font-size:12.5px;font-weight:700;">
          ${formatIdr(w.balance)}
        </td>
      </tr>
    `).join('')
    : `<tr><td colspan="2" style="padding:8px 0;color:#94A3B8;font-size:12px;">Belum ada dompet kas aktif.</td></tr>`;

  const creditRows = params.creditWallets.length > 0
    ? params.creditWallets.map((w) => `
      <tr>
        <td style="padding:7px 0;border-bottom:1px solid #1E293B;color:#CBD5E1;font-size:12px;">
          ${escapeHtml(w.name)}
        </td>
        <td style="padding:7px 0;border-bottom:1px solid #1E293B;text-align:right;color:#FBBF24;font-size:12px;font-weight:700;">
          ${formatIdr(w.balance)}
        </td>
      </tr>
    `).join('')
    : '';

  const billRows = params.upcomingBills.length > 0
    ? params.upcomingBills.map((b) => `
      <tr>
        <td style="padding:8px 0;border-bottom:1px solid #1E293B;color:#E2E8F0;font-size:12.5px;">
          <strong>${escapeHtml(b.title)}</strong>
          <span style="display:inline-block;margin-left:5px;padding:1px 6px;background:#0F172A;border:1px solid #334155;border-radius:6px;color:#94A3B8;font-size:10px;font-weight:700;">${escapeHtml(b.tenorLabel)}</span><br/>
          <span style="color:#94A3B8;font-size:11px;">Jatuh tempo: ${escapeHtml(b.dueLabel)}</span>
        </td>
        <td style="padding:8px 0;border-bottom:1px solid #1E293B;text-align:right;color:#FBBF24;font-size:12.5px;font-weight:800;">
          ${formatIdr(b.amount)}
        </td>
      </tr>
    `).join('')
    : `<tr><td colspan="2" style="padding:8px 0;color:#10B981;font-size:12.5px;font-weight:600;">Tidak ada tagihan aktif.</td></tr>`;

  const txRows = params.recentTxs.length > 0
    ? params.recentTxs.map((t) => {
        const isInc = t.type === 'income' || t.type === 'side_income';
        const tag = t.type === 'side_income' ? ' • Ojol/Sampingan' : '';
        return `
          <tr>
            <td style="padding:9px 0;border-bottom:1px solid #1E293B;color:#E2E8F0;font-size:12.5px;">
              <strong>${escapeHtml(t.note)}</strong><br/>
              <span style="color:#94A3B8;font-size:11px;">${escapeHtml(t.dateLabel)} • ${escapeHtml(t.walletName)}${tag}</span>
            </td>
            <td style="padding:9px 0;border-bottom:1px solid #1E293B;text-align:right;font-weight:800;font-size:12.5px;color:${isInc ? '#10B981' : '#F87171'};">
              ${isInc ? '+' : '-'}${formatIdr(t.amount)}
            </td>
          </tr>`;
      }).join('')
    : `<tr><td colspan="2" style="padding:10px 0;color:#94A3B8;font-size:12.5px;">Belum ada mutasi pada siklus ini.</td></tr>`;

  const insightItems = params.insights.map((line) => `
    <tr>
      <td style="vertical-align:top;padding:4px 8px 4px 0;color:#2DD4BF;font-size:13px;">•</td>
      <td style="padding:4px 0;color:#CBD5E1;font-size:12.5px;line-height:1.5;">${line}</td>
    </tr>
  `).join('');

  return `
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
</head>
<body style="margin:0;padding:18px;background-color:#070B14;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#F8FAFC;">
  <div style="max-width:560px;margin:0 auto;background:#0F172A;border:1px solid #1E293B;border-radius:22px;overflow:hidden;">
    
    <!-- HEADER -->
    <div style="padding:24px;background:linear-gradient(135deg,#0B292E 0%,#171B3A 100%);border-bottom:1px solid #1E293B;">
      <table width="100%" cellpadding="0" cellspacing="0">
        <tr>
          <td>
            <div style="font-size:10.5px;font-weight:800;letter-spacing:1.3px;color:#2DD4BF;text-transform:uppercase;">DOMPETGUA FINANCIAL STATEMENT</div>
            <h1 style="margin:6px 0 4px;font-size:20px;line-height:1.25;color:#FFFFFF;">Analisis Arus Kas</h1>
            <div style="font-size:12px;font-weight:700;color:#E2E8F0;">Siklus ${escapeHtml(params.cycleLabel)}</div>
            <div style="font-size:11px;color:#94A3B8;margin-top:2px;">Dicetak ${escapeHtml(params.generatedDateLabel)} WIB • Sisa ${params.daysLeftInCycle} hari ke gajian</div>
          </td>
          <td style="text-align:right;vertical-align:top;">
            <div style="display:inline-block;background:#0F172A;border:1px solid ${params.healthColor};border-radius:14px;padding:8px 12px;text-align:center;">
              <div style="font-size:9px;font-weight:800;letter-spacing:0.8px;color:#94A3B8;">HEALTH SCORE</div>
              <div style="font-size:19px;font-weight:900;color:${params.healthColor};line-height:1.2;">${params.healthScore}<span style="font-size:11px;color:#64748B;">/100</span></div>
              <div style="font-size:9.5px;font-weight:800;color:${params.healthColor};">${escapeHtml(params.healthLabel)}</div>
            </div>
          </td>
        </tr>
      </table>
    </div>

    <div style="padding:20px 22px;">

      <!-- EXECUTIVE CASHFLOW KPI GRID -->
      <table width="100%" cellpadding="0" cellspacing="0" style="margin-bottom:14px;">
        <tr>
          <td style="width:48.5%;background:#162033;border:1px solid #1E293B;padding:14px;border-radius:16px;vertical-align:top;">
            <div style="font-size:10px;color:#94A3B8;font-weight:800;letter-spacing:0.7px;">TOTAL PEMASUKAN</div>
            <div style="font-size:17px;font-weight:900;color:#10B981;margin:5px 0 3px;">+${formatIdr(params.totalIncome)}</div>
            ${params.sideIncome > 0
              ? `<div style="font-size:10.5px;color:#94A3B8;margin-bottom:2px;">Utama ${formatIdr(params.mainIncome)} • Ojol ${formatIdr(params.sideIncome)}</div>`
              : ''}
            <div>${formatDeltaBadge(params.totalIncome, params.prevTotalIncome, false)}</div>
          </td>
          <td style="width:3%;"></td>
          <td style="width:48.5%;background:#162033;border:1px solid #1E293B;padding:14px;border-radius:16px;vertical-align:top;">
            <div style="font-size:10px;color:#94A3B8;font-weight:800;letter-spacing:0.7px;">TOTAL PENGELUARAN</div>
            <div style="font-size:17px;font-weight:900;color:#F87171;margin:5px 0 3px;">-${formatIdr(params.totalExpense)}</div>
            <div>${formatDeltaBadge(params.totalExpense, params.prevTotalExpense, true)}</div>
          </td>
        </tr>
      </table>

      <!-- NET CASHFLOW & RATIO BAR -->
      <div style="background:#162033;border:1px solid #1E293B;padding:16px;border-radius:16px;margin-bottom:16px;">
        <table width="100%" cellpadding="0" cellspacing="0" style="margin-bottom:8px;">
          <tr>
            <td>
              <div style="font-size:10px;color:#94A3B8;font-weight:800;letter-spacing:0.8px;">NET CASHFLOW SIKLUS INI</div>
              <div style="font-size:20px;font-weight:900;color:${netColor};margin-top:3px;">
                ${net >= 0 ? '+' : ''}${formatIdr(net)}
              </div>
              <div style="margin-top:2px;">${formatDeltaBadge(net, prevNet, false)}</div>
            </td>
            <td style="text-align:right;vertical-align:top;">
              <div style="font-size:10px;color:#94A3B8;font-weight:800;letter-spacing:0.8px;">SAVINGS RATE</div>
              <div style="font-size:18px;font-weight:900;color:${params.savingsRate >= 20 ? '#2DD4BF' : '#FBBF24'};margin-top:3px;">
                ${params.savingsRate.toFixed(0)}%
              </div>
              <div style="font-size:10.5px;color:#94A3B8;">Target ideal ≥ 20%</div>
            </td>
          </tr>
        </table>

        <!-- Visual Ratio Bar -->
        <table width="100%" cellpadding="0" cellspacing="0" style="background:#0B1120;border-radius:99px;height:10px;overflow:hidden;margin:10px 0 6px;">
          <tr>
            <td style="width:${expenseBarPct}%;background:#F87171;height:10px;"></td>
            <td style="width:${savingsBarPct}%;background:#10B981;height:10px;"></td>
          </tr>
        </table>
        <table width="100%" cellpadding="0" cellspacing="0" style="font-size:11px;">
          <tr>
            <td style="color:#F87171;font-weight:700;">● Terpakai: ${expenseBarPct}%</td>
            <td style="text-align:right;color:#10B981;font-weight:700;">● Tersimpan: ${savingsBarPct}%</td>
          </tr>
        </table>

        <!-- Burn Rate & Runway -->
        <table width="100%" cellpadding="0" cellspacing="0" style="margin-top:12px;padding-top:12px;border-top:1px solid #1E293B;font-size:12px;">
          <tr>
            <td style="padding:3px 0;color:#94A3B8;">Rata-rata Pengeluaran / Hari (Daily Burn)</td>
            <td style="padding:3px 0;text-align:right;color:#F8FAFC;font-weight:700;">${formatIdr(params.dailyBurnRate)}/hari</td>
          </tr>
          <tr>
            <td style="padding:3px 0;color:#94A3B8;">Tagihan Jatuh Tempo ≤ 30 Hari</td>
            <td style="padding:3px 0;text-align:right;color:#FBBF24;font-weight:700;">${formatIdr(params.dueNext30Days)}</td>
          </tr>
          <tr>
            <td style="padding:3px 0;color:#94A3B8;">Ketahanan Dana Kas (Cash Runway)</td>
            <td style="padding:3px 0;text-align:right;color:#2DD4BF;font-weight:700;">
              ${params.cashRunwayDays >= 365 ? '> 1 Tahun' : `${params.cashRunwayDays} Hari`}
            </td>
          </tr>
        </table>
      </div>

      <!-- CATEGORY BREAKDOWN -->
      <div style="background:#162033;border:1px solid #1E293B;padding:16px;border-radius:16px;margin-bottom:16px;">
        <div style="font-size:10.5px;font-weight:800;color:#94A3B8;letter-spacing:0.9px;margin-bottom:12px;">PENGELUARAN PER KATEGORI</div>
        ${catRows}
      </div>

      <!-- WALLET & LIQUIDITY POSITION -->
      <div style="background:#162033;border:1px solid #1E293B;padding:16px;border-radius:16px;margin-bottom:16px;">
        <table width="100%" cellpadding="0" cellspacing="0" style="margin-bottom:10px;">
          <tr>
            <td style="font-size:10.5px;font-weight:800;color:#94A3B8;letter-spacing:0.9px;">ASET LIKUID & ALOKASI</td>
            <td style="text-align:right;font-size:13px;font-weight:900;color:#2DD4BF;">Total Kas: ${formatIdr(params.cashBalance)}</td>
          </tr>
        </table>
        ${allocBadges ? `<div style="margin-bottom:8px;">${allocBadges}</div>` : ''}
        <table width="100%" cellpadding="0" cellspacing="0">
          ${walletRows}
        </table>
        ${params.creditWallets.length > 0 ? `
          <div style="margin-top:12px;padding-top:10px;border-top:1px dashed #334155;">
            <table width="100%" cellpadding="0" cellspacing="0" style="margin-bottom:4px;">
              <tr>
                <td style="font-size:10px;font-weight:800;color:#94A3B8;letter-spacing:0.7px;">SISA LIMIT KREDIT & PAYLATER</td>
                <td style="text-align:right;font-size:12px;font-weight:800;color:#FBBF24;">${formatIdr(params.creditLimit)}</td>
              </tr>
            </table>
            <table width="100%" cellpadding="0" cellspacing="0">
              ${creditRows}
            </table>
          </div>
        ` : ''}
      </div>

      <!-- UPCOMING INSTALLMENTS & BILLS -->
      <div style="background:#162033;border:1px solid #1E293B;padding:16px;border-radius:16px;margin-bottom:16px;">
        <table width="100%" cellpadding="0" cellspacing="0" style="margin-bottom:8px;">
          <tr>
            <td style="font-size:10.5px;font-weight:800;color:#94A3B8;letter-spacing:0.9px;">TAGIHAN & CICILAN TERDEKAT</td>
            <td style="text-align:right;font-size:12px;font-weight:800;color:#FBBF24;">Total Tenor: ${formatIdr(params.totalUnpaidDebt)}</td>
          </tr>
        </table>
        <table width="100%" cellpadding="0" cellspacing="0">
          ${billRows}
        </table>
      </div>

      <!-- SMART CFO INSIGHTS -->
      <div style="background:linear-gradient(135deg,#0E292D 0%,#162033 100%);border:1px solid #1E3A3A;padding:16px;border-radius:16px;margin-bottom:16px;">
        <div style="font-size:10.5px;font-weight:800;color:#2DD4BF;letter-spacing:0.9px;margin-bottom:8px;">ANALISIS & REKOMENDASI OTOMATIS</div>
        <table width="100%" cellpadding="0" cellspacing="0">
          ${insightItems}
        </table>
      </div>

      <!-- RECENT TRANSACTIONS -->
      <div style="background:#162033;border:1px solid #1E293B;padding:16px;border-radius:16px;">
        <div style="font-size:10.5px;font-weight:800;color:#94A3B8;letter-spacing:0.9px;margin-bottom:8px;">8 MUTASI TERAKHIR SIKLUS INI</div>
        <table width="100%" cellpadding="0" cellspacing="0">
          ${txRows}
        </table>
      </div>

    </div>

    <!-- FOOTER -->
    <div style="padding:16px 24px;background:#090E1A;border-top:1px solid #1E293B;text-align:center;font-size:11px;color:#64748B;">
      Laporan otomatis dari <strong style="color:#94A3B8;">DompetGua</strong> • Powered by <strong style="color:#2DD4BF;">ArzuTech</strong>
    </div>
  </div>
</body>
</html>`;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const resendKey = Deno.env.get('RESEND_API_KEY');
    if (!resendKey) {
      return new Response(
        JSON.stringify({ error: 'RESEND_API_KEY belum diatur di Supabase Secrets.' }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY')!;
    const authHeader = req.headers.get('Authorization') ?? '';

    const supabase = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
    });

    const { data: { user }, error: authErr } = await supabase.auth.getUser();
    if (authErr || !user) {
      return new Response(
        JSON.stringify({ error: 'Sesi login tidak valid.' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    // Cek akses PRO saat enforce_pro_limits diaktifkan dari Admin Control
    const { data: sysStatus } = await supabase
      .from('system_status')
      .select('enforce_pro_limits')
      .eq('id', 1)
      .maybeSingle();

    if (sysStatus?.enforce_pro_limits === true) {
      const { data: profile } = await supabase
        .from('user_profiles')
        .select('is_admin, plan_tier, pro_expires_at')
        .eq('user_id', user.id)
        .maybeSingle();

      const nowMs = Date.now();
      const isAdmin = profile?.is_admin === true;
      const hasProfilePro =
        profile?.plan_tier === 'pro' &&
        (!profile.pro_expires_at || new Date(profile.pro_expires_at).getTime() > nowMs);

      let hasLicensePro = false;
      if (!isAdmin && !hasProfilePro) {
        const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
        if (serviceRoleKey) {
          const adminClient = createClient(supabaseUrl, serviceRoleKey);
          const { data: licRows } = await adminClient
            .from('pro_licenses')
            .select('code, expires_at')
            .eq('bound_user_id', user.id)
            .eq('status', 'active')
            .limit(5);

          hasLicensePro = (licRows ?? []).some(
            (l) => !l.expires_at || new Date(l.expires_at).getTime() > nowMs
          );
        }
      }

      if (!isAdmin && !hasProfilePro && !hasLicensePro) {
        return new Response(
          JSON.stringify({
            error: 'Fitur laporan email bulanan khusus pengguna DompetGua PRO.',
          }),
          { status: 403, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        );
      }
    }

    const { data: settings } = await supabase
      .from('app_settings')
      .select('report_emails, payday_date')
      .eq('user_id', user.id)
      .limit(1)
      .maybeSingle();

    const rawRecipients: string[] = Array.isArray(settings?.report_emails)
      ? settings.report_emails
      : [];
    const seen = new Set<string>();
    const recipients: string[] = [];
    for (const entry of rawRecipients) {
      if (typeof entry !== 'string') continue;
      const clean = entry.trim().toLowerCase();
      if (!EMAIL_REGEX.test(clean) || seen.has(clean)) continue;
      seen.add(clean);
      recipients.push(clean);
      if (recipients.length >= MAX_REPORT_RECIPIENTS) break;
    }

    if (recipients.length === 0 && user.email && EMAIL_REGEX.test(user.email.trim())) {
      recipients.push(user.email.trim().toLowerCase());
    }
    if (recipients.length === 0) {
      return new Response(
        JSON.stringify({ error: 'Alamat email tujuan belum diisi di Pengaturan.' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    const paydayDate = Number(settings?.payday_date ?? 28);
    const curCycle = getCycleWib(paydayDate, 0);
    const prevCycle = getCycleWib(paydayDate, -1);

    const now = new Date();
    const wNow = toWibPseudoDate(now);
    const todayWibUtc = new Date(
      Date.UTC(wNow.getUTCFullYear(), wNow.getUTCMonth(), wNow.getUTCDate()) - WIB_OFFSET_MS
    );
    const daysLeftInCycle = Math.min(
      31,
      Math.max(1, Math.round((curCycle.end.getTime() - todayWibUtc.getTime()) / (24 * 60 * 60 * 1000)))
    );

    const cycleLabel = `${formatWibDateShort(curCycle.start)} – ${formatWibDateFull(curCycle.displayEnd)}`;
    const generatedDateLabel = formatWibDateFull(now);

    const [{ data: walletsRaw }, { data: txsRaw }, { data: schedulesRaw }] = await Promise.all([
      supabase.from('wallets').select('*').eq('user_id', user.id),
      supabase
        .from('transactions')
        .select('*')
        .eq('user_id', user.id)
        .gte('created_at', prevCycle.start.toISOString())
        .order('created_at', { ascending: false }),
      supabase
        .from('installment_schedules')
        .select('*, installment_contracts(title, total_tenor)')
        .eq('user_id', user.id)
        .order('due_date', { ascending: true }),
    ]);

    const wallets = (walletsRaw ?? []) as WalletRow[];
    const allTxs = (txsRaw ?? []) as TxRow[];
    const schedules = (schedulesRaw ?? []) as ScheduleRow[];

    const walletMap = new Map<string, string>();
    const cashWalletsRaw: Array<{ name: string; balance: number }> = [];
    const creditWallets: Array<{ name: string; balance: number }> = [];
    const allocMap: Record<string, number> = {
      'Bank': 0,
      'E-Wallet': 0,
      'Kartu NFC': 0,
      'Tunai': 0,
    };
    let cashBalance = 0;
    let creditLimit = 0;

    for (const w of wallets) {
      const wName = w.name || 'Dompet';
      walletMap.set(w.id, wName);
      if (w.is_archived) continue;
      const bal = Number(w.balance ?? 0);
      const wType = (w.wallet_type ?? '').toLowerCase();
      if (wType === 'credit' || wType === 'paylater') {
        creditLimit += bal;
        creditWallets.push({ name: wName, balance: bal });
      } else {
        cashBalance += bal;
        cashWalletsRaw.push({ name: wName, balance: bal });
        if (wType === 'bank') allocMap['Bank'] += bal;
        else if (wType === 'ewallet') allocMap['E-Wallet'] += bal;
        else if (wType === 'nfc_card') allocMap['Kartu NFC'] += bal;
        else allocMap['Tunai'] += bal;
      }
    }

    cashWalletsRaw.sort((a, b) => b.balance - a.balance);
    const cashWallets = cashWalletsRaw.map((w) => ({
      name: w.name,
      balance: w.balance,
      sharePct: cashBalance > 0 ? Math.max(0, (w.balance / cashBalance) * 100) : 0,
    }));

    const allocations = Object.entries(allocMap)
      .filter(([, amt]) => amt > 0)
      .sort((a, b) => b[1] - a[1])
      .map(([label, amount]) => ({
        label,
        amount,
        pct: cashBalance > 0 ? (amount / cashBalance) * 100 : 0,
      }));

    const currentTxs: TxRow[] = [];
    const prevTxs: TxRow[] = [];
    for (const t of allTxs) {
      const dt = new Date(t.created_at);
      if (dt >= curCycle.start && dt < curCycle.end) {
        currentTxs.push(t);
      } else if (dt >= prevCycle.start && dt < curCycle.start) {
        prevTxs.push(t);
      }
    }

    let mainIncome = 0;
    let sideIncome = 0;
    let totalExpense = 0;
    const catMap = new Map<string, { name: string; amount: number; count: number }>();

    for (const t of currentTxs) {
      const amt = Number(t.amount ?? 0);
      if (t.type === 'income') {
        mainIncome += amt;
      } else if (t.type === 'side_income') {
        sideIncome += amt;
      } else if (t.type === 'expense') {
        totalExpense += amt;
        const catName = parseCategoryFromTx(t);
        const existing = catMap.get(catName);
        if (existing) {
          existing.amount += amt;
          existing.count += 1;
        } else {
          catMap.set(catName, { name: catName, amount: amt, count: 1 });
        }
      }
    }

    let prevTotalIncome = 0;
    let prevTotalExpense = 0;
    for (const t of prevTxs) {
      const amt = Number(t.amount ?? 0);
      if (t.type === 'income' || t.type === 'side_income') {
        prevTotalIncome += amt;
      } else if (t.type === 'expense') {
        prevTotalExpense += amt;
      }
    }

    const totalIncome = mainIncome + sideIncome;
    const netCashflow = totalIncome - totalExpense;
    const savingsRate = totalIncome > 0
      ? Math.min(100, Math.max(-100, (netCashflow / totalIncome) * 100))
      : 0;

    const elapsedDays = Math.min(
      31,
      Math.max(1, Math.floor((now.getTime() - curCycle.start.getTime()) / (24 * 60 * 60 * 1000)))
    );
    const dailyBurnRate = Math.round(totalExpense / elapsedDays);
    const cashRunwayDays = dailyBurnRate > 0 ? Math.floor(cashBalance / dailyBurnRate) : 999;

    const topCategories = Array.from(catMap.values())
      .sort((a, b) => b.amount - a.amount)
      .slice(0, 6)
      .map((c) => ({
        ...c,
        ratioPct: totalExpense > 0 ? (c.amount / totalExpense) * 100 : 0,
      }));

    const unpaidSchedules = schedules.filter((s) => s.status !== 'paid');
    const totalUnpaidDebt = unpaidSchedules.reduce(
      (sum, s) => sum + Number(s.amount_due ?? 0),
      0
    );

    const limit30 = new Date(now.getTime() + 30 * 24 * 60 * 60 * 1000);
    let dueNext30Days = 0;
    const upcomingBills = unpaidSchedules
      .map((s) => {
        const amt = Number(s.amount_due ?? 0);
        const rawTitle = s.installment_contracts?.title ?? 'Cicilan';
        const cleanTitle = rawTitle.replace(/\[Pinjaman\]/gi, '').trim() || 'Cicilan';
        const no = Number(s.installment_no ?? 1);
        const totalTenor = Number(s.installment_contracts?.total_tenor ?? 1);

        let dueLabel = 'Jadwal Aktif';
        if (s.due_date) {
          const d = new Date(s.due_date);
          if (!Number.isNaN(d.getTime())) {
            if (d < limit30) dueNext30Days += amt;
            dueLabel = formatWibDateFull(d);
          }
        }
        return {
          title: cleanTitle,
          tenorLabel: `Ke-${no}/${totalTenor}`,
          dueLabel,
          amount: amt,
        };
      })
      .slice(0, 5);

    let healthScore = 50;
    if (netCashflow > 0) healthScore += 20;
    if (savingsRate >= 20) healthScore += 15;
    if (cashBalance >= dueNext30Days && dueNext30Days > 0) healthScore += 15;
    if (dueNext30Days > cashBalance && dueNext30Days > 0) healthScore -= 20;
    if (netCashflow < 0) healthScore -= 15;
    healthScore = Math.min(100, Math.max(10, healthScore));

    const healthLabel =
      healthScore >= 75
        ? 'SANGAT SEHAT'
        : healthScore >= 45
        ? 'PERLU WASPADA'
        : 'PRIORITAS PELUNASAN';
    const healthColor =
      healthScore >= 75 ? '#10B981' : healthScore >= 45 ? '#FBBF24' : '#F87171';

    const insights: string[] = [];
    if (totalIncome > 0) {
      if (savingsRate >= 20) {
        insights.push(
          `Rasio tabungan siklus ini <strong>${savingsRate.toFixed(0)}%</strong> — sudah melampaui target ideal minimal 20%.`
        );
      } else if (netCashflow >= 0) {
        insights.push(
          `Arus kas surplus <strong>${formatIdr(netCashflow)}</strong> (${savingsRate.toFixed(0)}%), namun masih di bawah target tabungan ideal 20%.`
        );
      } else {
        insights.push(
          `Pengeluaran siklus ini melebihi pemasukan sebesar <strong>${formatIdr(Math.abs(netCashflow))}</strong>. Tahan belanja non-prioritas hingga gajian berikutnya.`
        );
      }
    }

    if (topCategories.length > 0) {
      const top = topCategories[0];
      insights.push(
        `Kategori pengeluaran terbesar berasal dari <strong>${escapeHtml(top.name)}</strong> sebesar <strong>${formatIdr(top.amount)}</strong> (${top.ratioPct.toFixed(0)}% dari total belanja).`
      );
    }

    if (dueNext30Days > 0) {
      if (cashBalance >= dueNext30Days) {
        insights.push(
          `Saldo kas saat ini (<strong>${formatIdr(cashBalance)}</strong>) cukup untuk menutup tagihan jatuh tempo ≤ 30 hari sebesar <strong>${formatIdr(dueNext30Days)}</strong>.`
        );
      } else {
        const gap = dueNext30Days - cashBalance;
        insights.push(
          `Perlu tambahan dana <strong>${formatIdr(gap)}</strong> agar saldo kas saat ini cukup menutup seluruh tagihan jatuh tempo ≤ 30 hari (<strong>${formatIdr(dueNext30Days)}</strong>).`
        );
      }
    }

    const safeDailyCap = Math.max(0, (cashBalance - dueNext30Days) / daysLeftInCycle);
    insights.push(
      `Batas aman belanja harian untuk sisa <strong>${daysLeftInCycle} hari</strong> siklus ini: <strong>${formatIdr(safeDailyCap)}/hari</strong> (burn rate saat ini ${formatIdr(dailyBurnRate)}/hari).`
    );

    const recentTxs = currentTxs.slice(0, 8).map((t) => ({
      note: (t.note || (t.type === 'expense' ? 'Pengeluaran' : 'Pemasukan')).trim(),
      walletName: (t.wallet_id && walletMap.get(t.wallet_id)) || 'Dompet',
      amount: Number(t.amount ?? 0),
      type: t.type,
      dateLabel: formatWibDateShort(new Date(t.created_at)),
    }));

    const html = buildReportHtml({
      cycleLabel,
      generatedDateLabel,
      daysLeftInCycle,
      cashBalance,
      creditLimit,
      mainIncome,
      sideIncome,
      totalIncome,
      totalExpense,
      prevTotalIncome,
      prevTotalExpense,
      totalUnpaidDebt,
      dueNext30Days,
      dailyBurnRate,
      cashRunwayDays,
      savingsRate,
      healthScore,
      healthLabel,
      healthColor,
      allocations,
      cashWallets,
      creditWallets,
      topCategories,
      upcomingBills,
      recentTxs,
      insights,
    });

    const resendRes = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${resendKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        from: 'DompetGua <laporan@arzutech.my.id>',
        to: recipients,
        subject: `Analisis Arus Kas DompetGua — Siklus ${cycleLabel}`,
        html,
      }),
    });

    const resendJson = await resendRes.json();
    if (!resendRes.ok) {
      return new Response(
        JSON.stringify({ error: resendJson?.message ?? 'Gagal mengirim email via Resend.' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    return new Response(
      JSON.stringify({ sent_to: recipients, id: resendJson.id }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ error: String(err) }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );
  }
});