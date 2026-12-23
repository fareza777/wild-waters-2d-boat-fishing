import React from "react";
import { staticFile } from "remotion";

export const FontLoader: React.FC = () => {
  const boldUrl = staticFile("assets/fonts/Rubik-Bold.ttf");
  const regUrl = staticFile("assets/fonts/Rubik-Regular.ttf");
  return (
    <style>{`
      @font-face {
        font-family: 'WildRubik';
        src: url('${regUrl}') format('truetype');
        font-weight: 400;
        font-style: normal;
      }
      @font-face {
        font-family: 'WildRubik';
        src: url('${boldUrl}') format('truetype');
        font-weight: 700;
        font-style: normal;
      }
      @font-face {
        font-family: 'WildRubik';
        src: url('${boldUrl}') format('truetype');
        font-weight: 900;
        font-style: normal;
      }
      * { box-sizing: border-box; }
    `}</style>
  );
};

export const THEME = {
  font: "'WildRubik', 'Segoe UI', system-ui, sans-serif",
  gold: "#FFD66B",
  goldDeep: "#E69B2E",
  emerald: "#2DE3B7",
  tealDeep: "#0A2A31",
  navyDeep: "#071824",
  coral: "#FF6E54",
  cream: "#FFF9EC",
};

interface PhoneMockupProps {
  screenSrc: string;
  width?: number;
  tiltDeg?: number;
  perspectiveRotateY?: number;
  glowColor?: string;
  style?: React.CSSProperties;
  children?: React.ReactNode;
}

export const PhoneMockup: React.FC<PhoneMockupProps> = ({
  screenSrc,
  width = 560,
  tiltDeg = 0,
  perspectiveRotateY = 0,
  glowColor = "rgba(45, 227, 183, 0.36)",
  style,
  children,
}) => {
  const height = Math.round(width * (1280 / 720));
  const bezel = Math.max(12, Math.round(width * 0.024));
  const outerRadius = Math.round(width * 0.095);
  const innerRadius = Math.max(18, outerRadius - bezel + 2);

  return (
    <div
      style={{
        position: "relative",
        width: width + bezel * 2,
        height: height + bezel * 2,
        borderRadius: outerRadius,
        padding: bezel,
        background: "linear-gradient(145deg, #3A4D56 0%, #152128 38%, #0C151B 75%, #2D3F47 100%)",
        boxShadow: `
          0 42px 95px rgba(2, 12, 18, 0.72),
          0 16px 36px rgba(2, 12, 18, 0.55),
          0 0 80px ${glowColor},
          inset 0 2px 3px rgba(255, 255, 255, 0.34),
          inset 0 -3px 6px rgba(0, 0, 0, 0.75)
        `,
        transform: `perspective(1600px) rotate(${tiltDeg}deg) rotateY(${perspectiveRotateY}deg)`,
        ...style,
      }}
    >
      {/* Top Speaker Notch / Camera Dot */}
      <div
        style={{
          position: "absolute",
          top: bezel + 10,
          left: "50%",
          transform: "translateX(-50%)",
          width: Math.round(width * 0.19),
          height: Math.round(width * 0.032),
          borderRadius: 999,
          background: "#091015",
          zIndex: 10,
          boxShadow: "0 2px 6px rgba(0,0,0,0.45)",
        }}
      />
      {/* Screen Container */}
      <div
        style={{
          position: "relative",
          width,
          height,
          borderRadius: innerRadius,
          overflow: "hidden",
          background: "#0B242B",
          boxShadow: "inset 0 0 0 1.5px rgba(255,255,255,0.12)",
        }}
      >
        <img
          src={staticFile(screenSrc)}
          style={{
            width: "100%",
            height: "100%",
            objectFit: "cover",
            display: "block",
          }}
        />
        {/* Subtle Glass Sheen */}
        <div
          style={{
            position: "absolute",
            inset: 0,
            background:
              "linear-gradient(128deg, rgba(255,255,255,0.14) 0%, rgba(255,255,255,0.03) 26%, rgba(255,255,255,0) 48%)",
            pointerEvents: "none",
          }}
        />
        {children}
      </div>
    </div>
  );
};

export const FeaturePill: React.FC<{
  text: string;
  bg?: string;
  color?: string;
  borderColor?: string;
  iconSrc?: string;
  fontSize?: number;
  style?: React.CSSProperties;
}> = ({
  text,
  bg = "rgba(8, 28, 36, 0.84)",
  color = "#FFF9EC",
  borderColor = "rgba(255, 214, 107, 0.65)",
  iconSrc,
  fontSize = 26,
  style,
}) => (
  <div
    style={{
      display: "inline-flex",
      alignItems: "center",
      gap: 12,
      padding: "12px 24px",
      borderRadius: 999,
      background: bg,
      border: `2.5px solid ${borderColor}`,
      boxShadow: "0 12px 28px rgba(0,0,0,0.34), inset 0 1px 0 rgba(255,255,255,0.22)",
      fontFamily: THEME.font,
      fontWeight: 900,
      fontSize,
      letterSpacing: "0.04em",
      color,
      textTransform: "uppercase",
      whiteSpace: "nowrap",
      ...style,
    }}
  >
    {iconSrc && (
      <img
        src={staticFile(iconSrc)}
        style={{ width: fontSize + 8, height: fontSize + 8, objectFit: "contain" }}
      />
    )}
    <span>{text}</span>
  </div>
);

export const F7BrandLockup: React.FC<{ scale?: number; style?: React.CSSProperties }> = ({
  scale = 1,
  style,
}) => (
  <div
    style={{
      display: "inline-flex",
      alignItems: "center",
      gap: 14 * scale,
      padding: `${10 * scale}px ${22 * scale}px`,
      borderRadius: 16 * scale,
      background: "#07060C",
      border: "2px solid rgba(255,255,255,0.16)",
      boxShadow: "0 14px 32px rgba(0,0,0,0.5)",
      ...style,
    }}
  >
    <img
      src={staticFile("assets/brand/f7_mark.svg")}
      style={{ height: 34 * scale, width: "auto", display: "block" }}
    />
    <div style={{ display: "flex", flexDirection: "column", lineHeight: 1.05 }}>
      <span
        style={{
          fontFamily: THEME.font,
          fontWeight: 900,
          fontSize: 20 * scale,
          letterSpacing: "0.12em",
          color: "#FFFFFF",
        }}
      >
        F7 DEVELOPER
      </span>
      <span
        style={{
          fontFamily: THEME.font,
          fontWeight: 400,
          fontSize: 12 * scale,
          letterSpacing: "0.16em",
          color: "#9AA4B8",
        }}
      >
        CRAFTED INDIE GAMES
      </span>
    </div>
  </div>
);

export const BubblesDecoration: React.FC<{
  seed?: number;
  count?: number;
  phase?: number;
  color?: string;
}> = ({ seed = 1, count = 18, phase = 0, color = "rgba(255,255,255,0.32)" }) => {
  const bubbles = Array.from({ length: count }, (_, i) => {
    const h = Math.sin((i + 1) * 78.233 + seed * 19.1) * 43758.5453;
    const f1 = h - Math.floor(h);
    const h2 = Math.sin((i + 7) * 41.91 + seed * 9.3) * 19283.123;
    const f2 = h2 - Math.floor(h2);
    const size = 10 + f1 * 34;
    const left = f1 * 96 + 2;
    const top = ((f2 * 100 - phase * (16 + f1 * 22)) % 110 + 110) % 110 - 5;
    return { size, left, top, opacity: 0.25 + f2 * 0.55 };
  });

  return (
    <div style={{ position: "absolute", inset: 0, overflow: "hidden", pointerEvents: "none" }}>
      {bubbles.map((b, idx) => (
        <div
          key={idx}
          style={{
            position: "absolute",
            left: `${b.left}%`,
            top: `${b.top}%`,
            width: b.size,
            height: b.size,
            borderRadius: "50%",
            border: `2px solid ${color}`,
            background:
              "radial-gradient(circle at 30% 30%, rgba(255,255,255,0.45), rgba(255,255,255,0.03) 65%)",
            opacity: b.opacity,
          }}
        />
      ))}
    </div>
  );
};
