import { useLayoutEffect, useRef, useState } from 'react'
import { addDays, dayNumber, formatDay, shortDay } from '../core/dates'
import type { TrendPoint } from '../core/weight'
import { Chips } from './components'
import { kg } from './format'

const H = 210
const PAD = { top: 12, right: 14, bottom: 24, left: 34 }
type Range = '30' | '90' | 'all'

/** Ganzzahlige oder halbe Schritte, höchstens fünf Linien. */
function ticks(min: number, max: number) {
  const step = [0.5, 1, 2, 5, 10, 20, 50].find((s) => (max - min) / s <= 4) ?? 100
  const lo = Math.floor(min / step) * step
  const hi = Math.max(lo + step, Math.ceil(max / step) * step)
  const out: number[] = []
  for (let v = lo; v <= hi + 1e-9; v += step) out.push(v)
  return out
}

export function WeightChart({ points }: { points: TrendPoint[] }) {
  const box = useRef<HTMLDivElement>(null)
  const [width, setWidth] = useState(320)
  const [range, setRange] = useState<Range>('90')
  const [active, setActive] = useState<number | null>(null)

  useLayoutEffect(() => {
    const el = box.current!
    const ro = new ResizeObserver(() => setWidth(el.clientWidth))
    ro.observe(el)
    return () => ro.disconnect()
  }, [])

  const end = dayNumber(points.at(-1)!.date)
  const inRange = points.filter((p) => range === 'all' || dayNumber(p.date) > end - Number(range))
  const shown = inRange.length >= 2 ? inRange : points.slice(-2)
  const start = dayNumber(shown[0]!.date)
  const span = Math.max(1, end - start)
  const values = shown.flatMap((p) => [p.kg, p.avg])
  const grid = ticks(Math.min(...values), Math.max(...values))
  const lo = grid[0]!
  const hi = grid.at(-1)!
  const x = (day: string) => PAD.left + ((dayNumber(day) - start) / span) * (width - PAD.left - PAD.right)
  const y = (v: number) => H - PAD.bottom - ((v - lo) / (hi - lo)) * (H - PAD.top - PAD.bottom)
  const line = shown.map((p, i) => `${i ? 'L' : 'M'}${x(p.date).toFixed(1)} ${y(p.avg).toFixed(1)}`).join('')
  const last = shown.at(-1)!
  const sel = active === null ? null : shown[Math.min(active, shown.length - 1)]!

  const pick = (clientX: number) => {
    const px = clientX - box.current!.getBoundingClientRect().left
    let best = 0
    shown.forEach((p, i) => { if (Math.abs(x(p.date) - px) < Math.abs(x(shown[best]!.date) - px)) best = i })
    setActive(best)
  }

  return (
    <div className="chart">
      <Chips label="Zeitraum" value={range} options={[['30', '30 Tage'], ['90', '90 Tage'], ['all', 'Alles']] as const} onChange={(r) => { setRange(r); setActive(null) }} />
      <div className="legend"><span><i className="key-line" />7-Tage-Schnitt</span><span><i className="key-dot" />Messung</span></div>
      <div
        ref={box}
        className="plot"
        tabIndex={0}
        role="group"
        aria-label={`Gewichtsverlauf, zuletzt ${kg(last.avg)} Kilogramm im Schnitt. Pfeiltasten zeigen einzelne Messungen.`}
        onPointerMove={(e) => pick(e.clientX)}
        onPointerDown={(e) => pick(e.clientX)}
        onPointerLeave={(e) => e.pointerType === 'mouse' && setActive(null)}
        onBlur={() => setActive(null)}
        onKeyDown={(e) => {
          if (e.key !== 'ArrowLeft' && e.key !== 'ArrowRight') return
          e.preventDefault()
          setActive((a) => Math.max(0, Math.min(shown.length - 1, (a ?? shown.length - 1) + (e.key === 'ArrowLeft' ? -1 : 1))))
        }}
      >
        <svg width={width} height={H} aria-hidden="true">
          {grid.map((v) => (
            <g key={v}>
              <line x1={PAD.left} x2={width - PAD.right} y1={y(v)} y2={y(v)} className="gridline" />
              <text x={PAD.left - 8} y={y(v) + 4} textAnchor="end">{v.toLocaleString('de-DE')}</text>
            </g>
          ))}
          <text x={PAD.left} y={H - 6}>{shortDay(shown[0]!.date)}</text>
          {span > 6 && <text x={(PAD.left + width - PAD.right) / 2} y={H - 6} textAnchor="middle">{shortDay(addDays(shown[0]!.date, Math.round(span / 2)))}</text>}
          <text x={width - PAD.right} y={H - 6} textAnchor="end">{shortDay(last.date)}</text>
          {shown.map((p) => <circle key={p.date} cx={x(p.date)} cy={y(p.kg)} r="3" className="dot" />)}
          <path d={line} className="avg" />
          {sel && <line x1={x(sel.date)} x2={x(sel.date)} y1={PAD.top} y2={H - PAD.bottom} className="cross" />}
          <circle cx={x((sel ?? last).date)} cy={y((sel ?? last).avg)} r="5" className="end" />
        </svg>
        {sel && (
          <div className="tip" role="status" style={{ left: Math.max(70, Math.min(width - 70, x(sel.date))) }}>
            <span>{formatDay(sel.date)}</span>
            <span><i className="key-line" /><b>{kg(sel.avg)} kg</b> Schnitt</span>
            <span><i className="key-dot" /><b>{kg(sel.kg)} kg</b> Messung</span>
          </div>
        )}
      </div>
    </div>
  )
}
