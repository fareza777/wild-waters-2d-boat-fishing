import React from "react";
import { AbsoluteFill, staticFile } from "remotion";
import { FontLoader, THEME, FeaturePill, F7BrandLockup, BubblesDecoration } from "../components/DesignSystem";

/**
 * Google Play Store Feature Graphic Banner (exact 1024x500).
 * Keeps center Play-button area visually balanced while showcasing:
 * - Hand-painted split-view gouache landscape & underwater rays
 * - Bold sculpted English title lockup: "WILD WATERS" + "2D BOAT FISHING"
 * - Pop-out leaping trophy fish & Expedition Boat
 * - Clean hook tagline + F7 Developer badge
 */
export const FeatureBanner: React.FC = () => {
  return (
    <AbsoluteFill
      style={{
        background: "#0B2B33",
        overflow: "hidden",
        fontFamily: THEME.font,
      }}
    >
      <FontLoader />

      {/* Full-Bleed Hand-Painted Gouache Split-View Backdrop */}
      <img
        src={staticFile("assets/ui/title_splash_bg.png")}
        style={{
          position: "absolute",
          width: "106%",
          height: "106%",
          left: "-3%",
          top: "-3%",
          objectFit: "cover",
          filter: "contrast(1.08) saturate(1.16) brightness(0.98)",
        }}
      />

      {/* Left Cinematic Scrim for razor-sharp Title Readability */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "linear-gradient(95deg, rgba(6, 26, 34, 0.88) 0%, rgba(8, 34, 42, 0.68) 42%, rgba(8, 34, 42, 0.14) 72%, rgba(6, 22, 28, 0.30) 100%)",
        }}
      />

      {/* Golden Sunbeam Accent Overlay */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "radial-gradient(circle at 64% 24%, rgba(255, 224, 132, 0.34) 0%, rgba(255, 198, 86, 0.08) 38%, rgba(0,0,0,0) 65%)",
        }}
      />

      <BubblesDecoration seed={5} count={14} color="rgba(255,255,255,0.28)" />

      {/* Dynamic Pop-Out Leaping Trophy Fish (Right Foreground) */}
      <img
        src={staticFile("assets/fish/fish_0.png")}
        style={{
          position: "absolute",
          right: 26,
          bottom: 24,
          width: 325,
          transform: "rotate(-16deg) scaleX(-1)",
          filter: "drop-shadow(0 18px 26px rgba(2, 16, 22, 0.62)) saturate(1.18)",
        }}
      />
      <img
        src={staticFile("assets/fish/fish_10.png")}
        style={{
          position: "absolute",
          right: 268,
          bottom: 4,
          width: 205,
          transform: "rotate(-10deg)",
          filter: "drop-shadow(0 12px 18px rgba(2, 16, 22, 0.52)) saturate(1.18)",
          opacity: 0.95,
        }}
      />

      {/* Crisp Water Splash Arc SVG behind leaping fish */}
      <svg
        width="1024"
        height="500"
        style={{ position: "absolute", inset: 0, pointerEvents: "none" }}
      >
        <path
          d="M 650 385 Q 765 265 935 340"
          fill="none"
          stroke="rgba(255,255,255,0.52)"
          strokeWidth="6"
          strokeLinecap="round"
          strokeDasharray="16 14"
        />
        <circle cx="885" cy="272" r="7" fill="rgba(255,250,220,0.85)" />
        <circle cx="920" cy="304" r="5" fill="rgba(255,250,220,0.75)" />
        <circle cx="715" cy="312" r="6" fill="rgba(255,250,220,0.8)" />
      </svg>

      {/* Left Hero Title Lockup */}
      <div
        style={{
          position: "absolute",
          left: 46,
          top: 44,
          display: "flex",
          flexDirection: "column",
          alignItems: "flex-start",
          gap: 14,
          maxWidth: 590,
        }}
      >
        {/* Top Tag Pill */}
        <FeaturePill
          text="2D OPEN-WATER BOAT FISHING"
          bg="linear-gradient(90deg, #167A6E, #1D9B84)"
          borderColor="#7AF5DC"
          fontSize={16}
          style={{ padding: "8px 18px" }}
        />

        {/* Sculpted Hero Game Title */}
        <div style={{ position: "relative", lineHeight: 0.90 }}>
          {/* 3D Depth Shadow Layer */}
          <div
            style={{
              position: "absolute",
              left: 0,
              top: 7,
              fontSize: 94,
              fontWeight: 900,
              letterSpacing: "-0.02em",
              color: "#062129",
              WebkitTextStroke: "10px #062129",
            }}
          >
            WILD WATERS
          </div>
          {/* Front Golden Cream Gradient Layer */}
          <div
            style={{
              position: "relative",
              fontSize: 94,
              fontWeight: 900,
              letterSpacing: "-0.02em",
              background: "linear-gradient(180deg, #FFFFFF 0%, #FFF4CE 48%, #FFD062 100%)",
              WebkitBackgroundClip: "text",
              WebkitTextFillColor: "transparent",
              filter: "drop-shadow(0 4px 14px rgba(0,0,0,0.45))",
            }}
          >
            WILD WATERS
          </div>
        </div>

        {/* High-Conversion Hook Subtitle */}
        <div
          style={{
            fontSize: 25,
            fontWeight: 700,
            color: "#EBF9F6",
            letterSpacing: "0.02em",
            textShadow: "0 3px 12px rgba(0,0,0,0.72)",
            marginTop: 4,
          }}
        >
          Cast Deep • Master Reel Tension • Catch{" "}
          <span style={{ color: THEME.gold }}>96 Real Species</span>
        </div>

        {/* Bottom Feature Badges Row */}
        <div style={{ display: "flex", gap: 12, marginTop: 12 }}>
          <FeaturePill
            text="4 BIOMES"
            fontSize={15}
            style={{ padding: "7px 16px" }}
            borderColor="rgba(122, 245, 220, 0.55)"
          />
          <FeaturePill
            text="480+ MORPHS"
            fontSize={15}
            style={{ padding: "7px 16px" }}
            borderColor="rgba(255, 214, 107, 0.72)"
            color={THEME.gold}
          />
          <FeaturePill
            text="PLAY OFFLINE"
            fontSize={15}
            style={{ padding: "7px 16px" }}
            borderColor="rgba(255, 255, 255, 0.45)"
          />
        </div>
      </div>

      {/* Official F7 Developer Corner Mark (Bottom Right Safe Margin) */}
      <F7BrandLockup
        scale={0.62}
        style={{
          position: "absolute",
          right: 22,
          top: 20,
        }}
      />

      {/* Crisp Frame Vignette */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          boxShadow: "inset 0 0 0 3px rgba(255, 244, 214, 0.16)",
          pointerEvents: "none",
        }}
      />
    </AbsoluteFill>
  );
};
