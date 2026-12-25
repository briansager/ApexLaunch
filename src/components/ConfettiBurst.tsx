import React from 'react';

export interface ConfettiEvent {
  id: number;
  palette?: string[];
  clayShards?: boolean;
}

const DEFAULT_PALETTE = ['#FFD12A', '#EF4444', '#22C55E', '#38BDF8', '#A855F7', '#EC4899', '#FFFFFF'];

export const ConfettiBurst: React.FC<{ bursts: ConfettiEvent[] }> = ({ bursts }) => {
  if (bursts.length === 0) return null;

  return (
    <div className="pointer-events-none fixed inset-0 z-50 overflow-hidden">
      {bursts.map((burst) => {
        const colors = burst.palette ?? DEFAULT_PALETTE;
        const count = burst.clayShards ? 34 : 26;
        return (
          <div key={burst.id} className="absolute left-1/2 top-1/2">
            {Array.from({ length: count }).map((_, i) => {
              const angle = (i / count) * Math.PI * 2 + (i % 3) * 0.14;
              const dist = 110 + ((i * 53) % 210);
              const tx = Math.round(Math.cos(angle) * dist);
              const ty = Math.round(Math.sin(angle) * dist + 45);
              const rot = (i % 2 === 0 ? 1 : -1) * (240 + ((i * 37) % 360));
              const isClay = burst.clayShards && i % 3 === 0;
              const color = isClay ? '#C2592B' : colors[i % colors.length];
              const size = isClay ? 13 : 8 + (i % 5) * 2;
              return (
                <span
                  key={i}
                  className="animate-confetti-piece absolute block border border-[#221C1A]"
                  style={
                    {
                      width: `${size}px`,
                      height: `${isClay ? size * 0.85 : size * 0.55}px`,
                      borderRadius: isClay ? '3px' : '2px',
                      backgroundColor: color,
                      '--tx': `${tx}px`,
                      '--ty': `${ty}px`,
                      '--rot': `${rot}deg`,
                    } as React.CSSProperties
                  }
                />
              );
            })}
          </div>
        );
      })}
    </div>
  );
};
