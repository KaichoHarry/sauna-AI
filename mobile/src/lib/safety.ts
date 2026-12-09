/**
 * 安全上限（design.md §6.5、仮の値・要確認）。
 * どの提案ロジックでも、この値で丸める。
 *
 * ⚠️ 値の変更は人間の確認を取ってから行う（CLAUDE.md）。
 *    サーバー側（Edge Functions）にも同じ値を置くため、変えるときは両方を合わせる。
 */
export const SAFETY_LIMITS = {
  /** サウナ1回の最大時間（秒） */
  maxSaunaSec: 12 * 60,
  /** 水風呂1回の最大時間（秒） */
  maxWaterSec: 2 * 60,
  /** 最大セット数 */
  maxSets: 4,
} as const;
