import React from "react";
import { AbsoluteFill, staticFile } from "remotion";
import {
  FontLoader,
  THEME,
  PhoneMockup,
  FeaturePill,
  BubblesDecoration,
} from "../components/DesignSystem";

interface ScreenshotSpec {
  id: string;
  eyebrow: string;
  eyebrowBg: string;
  eyebrowBorder: string;
  line1: string;
  line2Prefix?: string;
  line2Highlight: string;
  line2Suffix?: string;
  subtitle: string;
  screenSrc: string;
  bgBiome: string;
  bgGradient: string;
  glowColor: string;
  highlightColor: string;
  phoneTilt: number;
  phoneRotateY: number;
  bottomPills: Array<{ text: string; color?: string; border?: string }>;
  variant:
    | "hero"
    | "duel"
    | "sonar"
    | "morphs"
    | "fishpedia"
    | "aquarium"
    | "harbor"
    | "nature";
}

export const PLAYSTORE_SPECS: ScreenshotSpec[] = [
  {
    id: "PS01-SailAndCast",
    eyebrow: "COZY 2D OPEN-WATER FISHING",
    eyebrowBg: "linear-gradient(90deg, #13786C, #1EA48A)",
    eyebrowBorder: "#84F9DF",
    line1: "SAIL & CAST",
    line2Prefix: "INTO ",
    line2Highlight: "WILD WATERS",
    subtitle: "Explore 4 Hand-Painted Gouache Biomes at Your Own Pace",
    screenSrc: "screens/01_emerald_day.png",
    bgBiome: "assets/biomes/biome_river.png",
    bgGradient:
      "linear-gradient(180deg, rgba(8, 42, 49, 0.86) 0%, rgba(11, 58, 66, 0.72) 42%, rgba(6, 26, 36, 0.94) 100%)",
    glowColor: "rgba(62, 232, 189, 0.42)",
    highlightColor: "#FFD76A",
    phoneTilt: -3.2,
    phoneRotateY: 8,
    bottomPills: [
      { text: "4 EXPANSIVE BIOMES", border: "#76F5DA" },
      { text: "100% OFFLINE READY", color: "#FFD66B", border: "#FFD66B" },
    ],
    variant: "hero",
  },
  {
    id: "PS02-ReelDuel",
    eyebrow: "SKILL-BASED PHYSICS COMBAT",
    eyebrowBg: "linear-gradient(90deg, #C83E2B, #E6623B)",
    eyebrowBorder: "#FFC09F",
    line1: "MASTER THE",
    line2Highlight: "TENSION",
    line2Suffix: " DUEL",
    subtitle: "Feel Every Surge, Aerial Leap & Timed Counter Pull",
    screenSrc: "screens/02_coral_duel.png",
    bgBiome: "assets/biomes/biome_coral.png",
    bgGradient:
      "linear-gradient(170deg, rgba(42, 14, 24, 0.84) 0%, rgba(12, 46, 62, 0.80) 48%, rgba(5, 22, 34, 0.95) 100%)",
    glowColor: "rgba(255, 110, 84, 0.48)",
    highlightColor: "#FF8A65",
    phoneTilt: 3.4,
    phoneRotateY: -8,
    bottomPills: [
      { text: "REAL LINE TENSION", color: "#FFB39E", border: "#FF7752" },
      { text: "AERIAL COUNTERS", border: "#76F5DA" },
    ],
    variant: "duel",
  },
  {
    id: "PS03-HuntDepths",
    eyebrow: "MYSTERY UNDERWATER SHADOWS",
    eyebrowBg: "linear-gradient(90deg, #0D5D7A, #168CA8)",
    eyebrowBorder: "#7BEBFF",
    line1: "PING SONAR.",
    line2Prefix: "TRACK ",
    line2Highlight: "GIANTS",
    subtitle: "Scan Deep Drop-Offs & Strike on the Exact Bite Window",
    screenSrc: "screens/03_aiming_sonar.png",
    bgBiome: "assets/biomes/biome_lake.png",
    bgGradient:
      "linear-gradient(180deg, rgba(6, 30, 48, 0.88) 0%, rgba(8, 52, 68, 0.78) 50%, rgba(4, 20, 32, 0.96) 100%)",
    glowColor: "rgba(56, 232, 235, 0.45)",
    highlightColor: "#57F5E5",
    phoneTilt: -2.4,
    phoneRotateY: 6,
    bottomPills: [
      { text: "SHALLOW • MID • DEEP", color: "#7BEBFF", border: "#4BF0DC" },
      { text: "LIVE HOTSPOTS", border: "#FFD66B", color: "#FFD66B" },
    ],
    variant: "sonar",
  },
  {
    id: "PS04-RareMorphs",
    eyebrow: "480+ NATURAL COLLECTIBLES",
    eyebrowBg: "linear-gradient(90deg, #B87214, #E39F27)",
    eyebrowBorder: "#FFE799",
    line1: "LAND RARE",
    line2Highlight: "GIANT",
    line2Suffix: " MORPHS",
    subtitle: "Hunt Natural Albino, Golden, Melanistic & Deep-Glow Fish",
    screenSrc: "screens/04_trophy_catch.png",
    bgBiome: "assets/biomes/biome_coral.png",
    bgGradient:
      "linear-gradient(175deg, rgba(46, 30, 8, 0.86) 0%, rgba(15, 48, 54, 0.82) 52%, rgba(6, 22, 30, 0.96) 100%)",
    glowColor: "rgba(255, 214, 107, 0.52)",
    highlightColor: "#FFD35C",
    phoneTilt: 2.8,
    phoneRotateY: -6,
    bottomPills: [
      { text: "TROPHY & GIANT SIZES", color: "#FFD66B", border: "#FFD66B" },
      { text: "SHARE CATCH CARDS", border: "#84F9DF" },
    ],
    variant: "morphs",
  },
  {
    id: "PS05-Fishpedia",
    eyebrow: "REAL-WORLD MARINE BIOLOGY",
    eyebrowBg: "linear-gradient(90deg, #1E6B52, #2A9670)",
    eyebrowBorder: "#9CF7CE",
    line1: "COMPLETE",
    line2Prefix: "YOUR ",
    line2Highlight: "FISHPEDIA",
    subtitle: "96 Real Freshwater, Estuary & Coral Species to Discover",
    screenSrc: "screens/05_fishpedia.png",
    bgBiome: "assets/biomes/biome_mangrove.png",
    bgGradient:
      "linear-gradient(180deg, rgba(12, 38, 34, 0.88) 0%, rgba(16, 56, 48, 0.78) 48%, rgba(7, 24, 24, 0.95) 100%)",
    glowColor: "rgba(116, 240, 178, 0.42)",
    highlightColor: "#6FF5B9",
    phoneTilt: -2.8,
    phoneRotateY: 7,
    bottomPills: [
      { text: "96 REAL SPECIES", color: "#8DF5C4", border: "#6BF2B3" },
      { text: "PERSONAL RECORDS", border: "#FFD66B", color: "#FFD66B" },
    ],
    variant: "fishpedia",
  },
  {
    id: "PS06-LiveAquarium",
    eyebrow: "INTERACTIVE TROPHY SHOWCASE",
    eyebrowBg: "linear-gradient(90deg, #0E708A, #1DA8C4)",
    eyebrowBorder: "#96F3FF",
    line1: "BUILD YOUR",
    line2Prefix: "LIVE ",
    line2Highlight: "AQUARIUM",
    subtitle: "Display Trophy Catches & Tap the Glass to Watch Them React",
    screenSrc: "screens/06_aquarium.png",
    bgBiome: "assets/biomes/biome_coral.png",
    bgGradient:
      "linear-gradient(180deg, rgba(6, 44, 64, 0.88) 0%, rgba(10, 74, 92, 0.76) 46%, rgba(4, 24, 38, 0.96) 100%)",
    glowColor: "rgba(68, 224, 255, 0.48)",
    highlightColor: "#6BEBFF",
    phoneTilt: 2.6,
    phoneRotateY: -7,
    bottomPills: [
      { text: "TAP GLASS INTERACTION", color: "#8FF2FF", border: "#5CE6FF" },
      { text: "SWIPE TROPHY STATS", border: "#FFD66B", color: "#FFD66B" },
    ],
    variant: "aquarium",
  },
  {
    id: "PS07-HarborPier",
    eyebrow: "TRANSPARENT PROGRESSION • NO GACHA",
    eyebrowBg: "linear-gradient(90deg, #9C5318, #D17B26)",
    eyebrowBorder: "#FFD994",
    line1: "DOCK, SELL",
    line2Prefix: "& ",
    line2Highlight: "UPGRADE",
    subtitle: "Fill Your Boat Cooler, Earn +20% Pier Bonus & Custom Paints",
    screenSrc: "screens/07_harbor_pier.png",
    bgBiome: "assets/biomes/biome_river.png",
    bgGradient:
      "linear-gradient(180deg, rgba(44, 26, 12, 0.88) 0%, rgba(22, 46, 48, 0.80) 48%, rgba(8, 22, 28, 0.96) 100%)",
    glowColor: "rgba(255, 190, 92, 0.46)",
    highlightColor: "#FFCA5C",
    phoneTilt: -2.6,
    phoneRotateY: 6,
    bottomPills: [
      { text: "+20% PIER BONUS", color: "#FFD66B", border: "#FFD66B" },
      { text: "4 BOATS & HULL PAINTS", border: "#84F9DF" },
    ],
    variant: "harbor",
  },
  {
    id: "PS08-PureNature",
    eyebrow: "DAY-TO-NIGHT • ZERO NOISE",
    eyebrowBg: "linear-gradient(90deg, #1E315E, #32508C)",
    eyebrowBorder: "#A8C7FF",
    line1: "PURE NATURE.",
    line2Highlight: "PLAY",
    line2Suffix: " ANYWHERE",
    subtitle: "Relaxing Natural Soundscape, Live Weather & Offline Fish Traps",
    screenSrc: "screens/08_night_harbor.png",
    bgBiome: "assets/biomes/biome_lake.png",
    bgGradient:
      "linear-gradient(180deg, rgba(10, 18, 42, 0.90) 0%, rgba(12, 32, 56, 0.80) 50%, rgba(5, 14, 28, 0.96) 100%)",
    glowColor: "rgba(255, 206, 112, 0.44)",
    highlightColor: "#FFD76E",
    phoneTilt: 2.2,
    phoneRotateY: -5,
    bottomPills: [
      { text: "NATURAL SOUNDSCAPE", color: "#B8D6FF", border: "#84B5FF" },
      { text: "OFFLINE FISH TRAPS", color: "#FFD66B", border: "#FFD66B" },
    ],
    variant: "nature",
  },
];

export const PlayStoreScreenshot: React.FC<{ spec: ScreenshotSpec }> = ({ spec }) => {
  return (
    <AbsoluteFill
      style={{
        background: "#071C24",
        fontFamily: THEME.font,
        overflow: "hidden",
      }}
    >
      <FontLoader />

      {/* Blurred Painterly Biome Backdrop */}
      <img
        src={staticFile(spec.bgBiome)}
        style={{
          position: "absolute",
          width: "160%",
          height: "100%",
          left: "-30%",
          top: 0,
          objectFit: "cover",
          filter: "blur(10px) saturate(1.25) brightness(0.72)",
        }}
      />

      {/* Rich Atmospheric Gradient Overlay */}
      <div style={{ position: "absolute", inset: 0, background: spec.bgGradient }} />

      {/* Top Radial Spotlight behind Headline */}
      <div
        style={{
          position: "absolute",
          top: -120,
          left: "50%",
          transform: "translateX(-50%)",
          width: 980,
          height: 620,
          borderRadius: "50%",
          background: `radial-gradient(circle, ${spec.glowColor} 0%, rgba(0,0,0,0) 70%)`,
          opacity: 0.72,
        }}
      />

      {/* Variant-Specific Background Motion & Graphic Accents */}
      {spec.variant === "sonar" && (
        <svg width="1080" height="1920" style={{ position: "absolute", inset: 0 }}>
          {[220, 340, 460, 580].map((r, i) => (
            <circle
              key={i}
              cx="540"
              cy="1130"
              r={r}
              fill="none"
              stroke="rgba(75, 240, 220, 0.34)"
              strokeWidth={i === 0 ? 5 : 3}
              strokeDasharray={i % 2 === 1 ? "22 16" : undefined}
            />
          ))}
        </svg>
      )}

      {spec.variant === "duel" && (
        <svg width="1080" height="1920" style={{ position: "absolute", inset: 0 }}>
          {/* Dynamic diagonal kinetic speed streaks */}
          {[0, 1, 2, 3, 4, 5].map((i) => (
            <line
              key={i}
              x1={-120 + i * 240}
              y1={1920}
              x2={320 + i * 240}
              y2={380}
              stroke="rgba(255, 130, 92, 0.16)"
              strokeWidth={18 + (i % 2) * 14}
            />
          ))}
        </svg>
      )}

      {spec.variant === "morphs" && (
        <svg width="1080" height="1920" style={{ position: "absolute", inset: 0 }}>
          {/* Golden Sunburst Rays behind Trophy Phone */}
          {Array.from({ length: 12 }, (_, i) => {
            const ang = (i * 30 * Math.PI) / 180;
            return (
              <line
                key={i}
                x1="540"
                y1="1080"
                x2={540 + Math.cos(ang) * 900}
                y2={1080 + Math.sin(ang) * 900}
                stroke="rgba(255, 214, 107, 0.12)"
                strokeWidth="44"
              />
            );
          })}
        </svg>
      )}

      <BubblesDecoration seed={spec.id.length * 3} count={22} color="rgba(255,255,255,0.26)" />

      {/* TOP HOOK HEADER BLOCK (Huge Bold Play Store Typography) */}
      <div
        style={{
          position: "absolute",
          top: 66,
          left: 52,
          right: 52,
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          textAlign: "center",
          zIndex: 20,
        }}
      >
        <FeaturePill
          text={spec.eyebrow}
          bg={spec.eyebrowBg}
          borderColor={spec.eyebrowBorder}
          fontSize={22}
          style={{ padding: "10px 26px", marginBottom: 22 }}
        />

        {/* 2-Line Giant High-Conversion Headline */}
        <div
          style={{
            fontSize: 102,
            fontWeight: 900,
            lineHeight: 0.94,
            letterSpacing: "-0.025em",
            color: "#FFFFFF",
            textShadow: "0 10px 26px rgba(2, 12, 18, 0.72), 0 4px 0 rgba(4, 20, 28, 0.85)",
          }}
        >
          <div>{spec.line1}</div>
          <div>
            {spec.line2Prefix}
            <span
              style={{
                color: spec.highlightColor,
                textShadow: `0 10px 26px rgba(2, 12, 18, 0.80), 0 4px 0 rgba(4, 20, 28, 0.90), 0 0 32px ${spec.glowColor}`,
              }}
            >
              {spec.line2Highlight}
            </span>
            {spec.line2Suffix}
          </div>
        </div>

        {/* Clean High-Contrast Sub-Hook */}
        <div
          style={{
            marginTop: 18,
            fontSize: 32,
            fontWeight: 700,
            color: "#E4F6F4",
            maxWidth: 880,
            lineHeight: 1.24,
            textShadow: "0 4px 12px rgba(0,0,0,0.65)",
          }}
        >
          {spec.subtitle}
        </div>
      </div>

      {/* CENTERPIECE 3D-TILTED FLAGSHIP PHONE MOCKUP */}
      <div
        style={{
          position: "absolute",
          top: 486,
          left: "50%",
          transform: "translateX(-50%)",
          zIndex: 15,
        }}
      >
        <PhoneMockup
          screenSrc={spec.screenSrc}
          width={655}
          tiltDeg={spec.phoneTilt}
          perspectiveRotateY={spec.phoneRotateY}
          glowColor={spec.glowColor}
        />
      </div>

      {/* POP-OUT 3D FOREGROUND STORYTELLING ELEMENTS BREAKING OUTSIDE THE PHONE! */}
      {spec.variant === "hero" && (
        <>
          <img
            src={staticFile("assets/fish/fish_0.png")}
            style={{
              position: "absolute",
              right: -24,
              bottom: 245,
              width: 390,
              zIndex: 28,
              transform: "rotate(-18deg) scaleX(-1)",
              filter: "drop-shadow(0 22px 30px rgba(0, 12, 18, 0.72)) saturate(1.18)",
            }}
          />
          <img
            src={staticFile("assets/boats/boat_0.png")}
            style={{
              position: "absolute",
              left: -18,
              bottom: 295,
              width: 315,
              zIndex: 28,
              transform: "rotate(7deg)",
              filter: "drop-shadow(0 20px 28px rgba(0, 12, 18, 0.72))",
            }}
          />
          {/* Floating Splash Arcs */}
          <svg width="1080" height="1920" style={{ position: "absolute", inset: 0, zIndex: 26 }}>
            <path
              d="M 670 1560 Q 820 1350 1010 1445"
              fill="none"
              stroke="rgba(255, 255, 255, 0.72)"
              strokeWidth="7"
              strokeLinecap="round"
              strokeDasharray="18 14"
            />
          </svg>
        </>
      )}

      {spec.variant === "duel" && (
        <>
          {/* Pop-out Live Tension Gauge Callout Card */}
          <div
            style={{
              position: "absolute",
              left: 36,
              top: 635,
              width: 345,
              padding: "18px 22px",
              borderRadius: 24,
              background: "rgba(12, 22, 32, 0.92)",
              border: "3px solid #FF7752",
              boxShadow: "0 20px 44px rgba(0,0,0,0.68)",
              transform: "rotate(-6deg)",
              zIndex: 30,
            }}
          >
            <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 10 }}>
              <span style={{ fontSize: 22, fontWeight: 900, color: "#FF7752", letterSpacing: "0.06em" }}>
                LINE TENSION
              </span>
              <span
                style={{
                  fontSize: 18,
                  fontWeight: 900,
                  color: "#0A2018",
                  background: "#48E5A8",
                  padding: "4px 12px",
                  borderRadius: 99,
                }}
              >
                SAFE ZONE
              </span>
            </div>
            <div
              style={{
                height: 22,
                borderRadius: 99,
                background: "linear-gradient(90deg, #3B82F6 0%, #2FE3A8 28%, #2FE3A8 72%, #FF5542 100%)",
                position: "relative",
                boxShadow: "inset 0 2px 6px rgba(0,0,0,0.45)",
              }}
            >
              <div
                style={{
                  position: "absolute",
                  left: "64%",
                  top: -5,
                  width: 12,
                  height: 32,
                  borderRadius: 6,
                  background: "#FFFFFF",
                  boxShadow: "0 0 12px #FFFFFF",
                }}
              />
            </div>
          </div>

          <img
            src={staticFile("assets/fish/fish_8.png")}
            style={{
              position: "absolute",
              right: -24,
              bottom: 225,
              width: 390,
              zIndex: 28,
              transform: "rotate(-18deg) scaleX(-1)",
              filter: "drop-shadow(0 24px 32px rgba(0,0,0,0.72)) saturate(1.22)",
            }}
          />
        </>
      )}

      {spec.variant === "sonar" && (
        <>
          {/* Pop-out Strike Badge */}
          <div
            style={{
              position: "absolute",
              right: 36,
              top: 600,
              width: 190,
              height: 190,
              borderRadius: "50%",
              background: "linear-gradient(145deg, #FF5B45, #CC291F)",
              border: "7px solid #FFE45E",
              boxShadow: "0 18px 40px rgba(0,0,0,0.62), 0 0 50px rgba(255, 228, 94, 0.55)",
              display: "flex",
              flexDirection: "column",
              alignItems: "center",
              justifyContent: "center",
              transform: "rotate(10deg)",
              zIndex: 30,
            }}
          >
            <div style={{ fontSize: 66, fontWeight: 900, color: "#FFFFFF", lineHeight: 0.9 }}>!</div>
            <div style={{ fontSize: 22, fontWeight: 900, color: "#FFE45E", letterSpacing: "0.06em" }}>
              SET HOOK
            </div>
          </div>

          {/* Floating Depth Markers Left */}
          <div
            style={{
              position: "absolute",
              left: 34,
              bottom: 330,
              display: "flex",
              flexDirection: "column",
              gap: 12,
              zIndex: 30,
            }}
          >
            <FeaturePill text="SHALLOW • 4m" fontSize={21} bg="rgba(14, 78, 92, 0.92)" borderColor="#7BEBFF" />
            <FeaturePill text="MID ZONE • 14m" fontSize={21} bg="rgba(10, 56, 78, 0.92)" borderColor="#4BF0DC" />
            <FeaturePill text="DEEP DROP • 32m" fontSize={21} bg="rgba(8, 30, 54, 0.94)" borderColor="#FFD66B" color="#FFD66B" />
          </div>
        </>
      )}

      {spec.variant === "morphs" && (
        <>
          {/* Floating Rare Morph Stamps */}
          <div
            style={{
              position: "absolute",
              left: 30,
              top: 610,
              display: "flex",
              flexDirection: "column",
              gap: 14,
              transform: "rotate(-5deg)",
              zIndex: 30,
            }}
          >
            <FeaturePill text="★ GOLDEN MORPH" fontSize={22} bg="linear-gradient(90deg,#B06D0E,#E09A1F)" borderColor="#FFF0A8" />
            <FeaturePill text="✦ ALBINO VARIANT" fontSize={22} bg="rgba(34,48,58,0.92)" borderColor="#FFFFFF" />
            <FeaturePill text="◈ DEEP-GLOW" fontSize={22} bg="rgba(12,48,68,0.94)" borderColor="#52FFF0" color="#89FFF6" />
          </div>

          <img
            src={staticFile("assets/fish/fish_3.png")}
            style={{
              position: "absolute",
              right: -25,
              bottom: 240,
              width: 370,
              zIndex: 28,
              transform: "rotate(-12deg) scaleX(-1)",
              filter: "drop-shadow(0 22px 30px rgba(0,0,0,0.72)) sepia(0.25) saturate(1.45)",
            }}
          />
        </>
      )}

      {spec.variant === "fishpedia" && (
        <>
          <div
            style={{
              position: "absolute",
              right: 32,
              top: 590,
              padding: "18px 26px",
              borderRadius: 24,
              background: "linear-gradient(145deg, #1E7A5F, #135444)",
              border: "3.5px solid #9CF7CE",
              boxShadow: "0 20px 42px rgba(0,0,0,0.65)",
              transform: "rotate(7deg)",
              textAlign: "center",
              zIndex: 30,
            }}
          >
            <div style={{ fontSize: 58, fontWeight: 900, color: "#FFD66B", lineHeight: 0.95 }}>96</div>
            <div style={{ fontSize: 20, fontWeight: 900, color: "#FFFFFF", letterSpacing: "0.08em" }}>
              REAL SPECIES
            </div>
          </div>

          <img
            src={staticFile("assets/fish/fish_1.png")}
            style={{
              position: "absolute",
              left: -30,
              bottom: 255,
              width: 330,
              zIndex: 28,
              transform: "rotate(14deg)",
              filter: "drop-shadow(0 20px 26px rgba(0,0,0,0.72))",
            }}
          />
        </>
      )}

      {spec.variant === "aquarium" && (
        <>
          <FeaturePill
            text="TAP GLASS TO INTERACT!"
            bg="linear-gradient(90deg, #117C9C, #1EAED1)"
            borderColor="#A6F6FF"
            fontSize={23}
            style={{
              position: "absolute",
              left: 38,
              top: 620,
              transform: "rotate(-6deg)",
              zIndex: 30,
            }}
          />
          <img
            src={staticFile("assets/fish/fish_8.png")}
            style={{
              position: "absolute",
              right: -20,
              bottom: 280,
              width: 310,
              zIndex: 28,
              transform: "rotate(-10deg) scaleX(-1)",
              filter: "drop-shadow(0 20px 28px rgba(0,0,0,0.68)) saturate(1.22)",
            }}
          />
          <img
            src={staticFile("assets/fish/fish_10.png")}
            style={{
              position: "absolute",
              left: -15,
              bottom: 230,
              width: 260,
              zIndex: 28,
              transform: "rotate(12deg)",
              filter: "drop-shadow(0 18px 24px rgba(0,0,0,0.68))",
            }}
          />
        </>
      )}

      {spec.variant === "harbor" && (
        <>
          <div
            style={{
              position: "absolute",
              right: 34,
              top: 600,
              padding: "16px 26px",
              borderRadius: 24,
              background: "linear-gradient(145deg, #D9851E, #A85B0F)",
              border: "3.5px solid #FFE8A3",
              boxShadow: "0 20px 42px rgba(0,0,0,0.65)",
              transform: "rotate(8deg)",
              textAlign: "center",
              zIndex: 30,
            }}
          >
            <div style={{ fontSize: 50, fontWeight: 900, color: "#FFFFFF", lineHeight: 0.95 }}>+20%</div>
            <div style={{ fontSize: 19, fontWeight: 900, color: "#FFF2BE", letterSpacing: "0.06em" }}>
              PIER BONUS
            </div>
          </div>

          <img
            src={staticFile("assets/boats/boat_3.png")}
            style={{
              position: "absolute",
              left: -20,
              bottom: 230,
              width: 375,
              zIndex: 28,
              transform: "rotate(-5deg)",
              filter: "drop-shadow(0 22px 32px rgba(0,0,0,0.75))",
            }}
          />
        </>
      )}

      {spec.variant === "nature" && (
        <>
          {/* Warm Glowing Moon & Lantern Feature Callout */}
          <div
            style={{
              position: "absolute",
              left: 36,
              top: 615,
              padding: "16px 24px",
              borderRadius: 22,
              background: "rgba(12, 24, 48, 0.92)",
              border: "3px solid #FFD66B",
              boxShadow: "0 20px 44px rgba(0,0,0,0.65), 0 0 36px rgba(255,214,107,0.32)",
              transform: "rotate(-6deg)",
              zIndex: 30,
            }}
          >
            <div style={{ fontSize: 22, fontWeight: 900, color: "#FFD66B" }}>NO INSTRUMENTAL NOISE</div>
            <div style={{ fontSize: 19, fontWeight: 700, color: "#DCEBFF", marginTop: 4 }}>
              Pure Waves, Rain & River Audio
            </div>
          </div>
          <img
            src={staticFile("assets/ui/icon_trap.png")}
            style={{
              position: "absolute",
              right: 36,
              bottom: 260,
              width: 165,
              zIndex: 28,
              transform: "rotate(10deg)",
              filter: "drop-shadow(0 18px 26px rgba(0,0,0,0.72))",
            }}
          />
        </>
      )}

      {/* BOTTOM GRADIENT FOOTER & FEATURE PILLS */}
      <div
        style={{
          position: "absolute",
          left: 0,
          right: 0,
          bottom: 0,
          height: 230,
          background:
            "linear-gradient(180deg, rgba(4, 16, 24, 0) 0%, rgba(4, 16, 24, 0.88) 45%, rgba(4, 16, 24, 0.98) 100%)",
          display: "flex",
          alignItems: "flex-end",
          justifyContent: "center",
          paddingBottom: 56,
          gap: 18,
          zIndex: 35,
        }}
      >
        {spec.bottomPills.map((p, idx) => (
          <FeaturePill
            key={idx}
            text={p.text}
            color={p.color || "#FFFFFF"}
            borderColor={p.border || "rgba(255,255,255,0.55)"}
            fontSize={24}
            style={{ padding: "14px 28px" }}
          />
        ))}
      </div>
    </AbsoluteFill>
  );
};
