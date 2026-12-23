import React from "react";
import {
  AbsoluteFill,
  Audio,
  Sequence,
  interpolate,
  spring,
  staticFile,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";
import {
  FontLoader,
  THEME,
  PhoneMockup,
  FeaturePill,
  F7BrandLockup,
  BubblesDecoration,
} from "../components/DesignSystem";

/**
 * PREMIUM FULL-HOOK PORTRAIT PROMO VIDEO (1080x1920, 30fps, 900 frames = 30.0s)
 * Google Play Portrait / YouTube Shorts / Reels / TikTok
 *
 * Strictly ZERO musical instruments — synced to promo_soundscape.wav (pure natural water,
 * wind, sonar ping, line cast, bite strike, reel drag clicks, splashes & night ambience).
 */

const BIOMES = [
  { name: "EMERALD RIVER", tag: "Freshwater Creek", img: "assets/biomes/biome_river.png", boat: "assets/boats/boat_0.png", accent: "#6FF2C9" },
  { name: "MISTY PINE LAKE", tag: "Deep Alpine Basin", img: "assets/biomes/biome_lake.png", boat: "assets/boats/boat_1.png", accent: "#8BE4FF" },
  { name: "MANGROVE ESTUARY", tag: "Brackish Channels", img: "assets/biomes/biome_mangrove.png", boat: "assets/boats/boat_2.png", accent: "#F2D172" },
  { name: "TROPICAL CORAL COAST", tag: "Turquoise Drop-Off", img: "assets/biomes/biome_coral.png", boat: "assets/boats/boat_3.png", accent: "#FF9F7A" },
];

const Scene1Hook: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const textPop = spring({ frame: frame - 8, fps, config: { damping: 12, stiffness: 170 } });
  const sonar1 = interpolate(frame, [12, 52], [0.1, 2.2], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  const sonarOp = interpolate(frame, [12, 30, 52], [0, 0.85, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  const shadowX = interpolate(frame, [26, 70], [-520, 1280], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  const splashFlash = interpolate(frame, [52, 58, 72], [0, 0.92, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  const shake = frame >= 52 && frame <= 66 ? Math.sin(frame * 3.1) * 14 : 0;

  return (
    <AbsoluteFill
      style={{
        background: "radial-gradient(circle at 50% 30%, #104958 0%, #051B26 70%, #020D14 100%)",
        fontFamily: THEME.font,
        transform: `translate(${shake}px, ${shake * 0.5}px)`,
      }}
    >
      {/* Underwater Caustic Glow */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "linear-gradient(180deg, rgba(64, 224, 208, 0.25) 0%, rgba(12, 66, 82, 0.08) 45%, rgba(2, 12, 18, 0.85) 100%)",
        }}
      />
      <BubblesDecoration seed={11} count={28} phase={frame / 18} color="rgba(120, 245, 232, 0.36)" />

      {/* Expanding Sonar Pulse Rings */}
      <svg width="1080" height="1920" style={{ position: "absolute", inset: 0 }}>
        <circle
          cx="540"
          cy="1040"
          r={240 * sonar1}
          fill="none"
          stroke="#4BF0DC"
          strokeWidth="8"
          opacity={sonarOp}
        />
        <circle
          cx="540"
          cy="1040"
          r={150 * sonar1}
          fill="none"
          stroke="#FFD66B"
          strokeWidth="5"
          strokeDasharray="24 18"
          opacity={sonarOp * 0.9}
        />
      </svg>

      {/* Massive Mystery Giant Silhouette Darting Across the Depths! */}
      <img
        src={staticFile("assets/fish/fish_8.png")}
        style={{
          position: "absolute",
          left: shadowX,
          top: 930 + Math.sin(frame * 0.22) * 32,
          width: 720,
          filter: "brightness(0.06) drop-shadow(0 0 38px rgba(75, 240, 220, 0.55))",
          transform: "rotate(-6deg)",
        }}
      />

      {/* Explosive Splash Trout Breach at frame 52! */}
      {frame >= 50 && (
        <img
          src={staticFile("assets/fish/fish_0.png")}
          style={{
            position: "absolute",
            left: "50%",
            top: interpolate(frame, [50, 74], [1320, 820], { extrapolateRight: "clamp" }),
            width: 680,
            transform: `translateX(-50%) rotate(${interpolate(frame, [50, 82], [-28, 12])}deg) scale(${interpolate(frame, [50, 62], [0.55, 1.08], { extrapolateRight: "clamp" })})`,
            filter: "drop-shadow(0 30px 44px rgba(0,0,0,0.75)) saturate(1.2)",
          }}
        />
      )}

      {/* Bold 3-Second Hook Kinetic Text */}
      <div
        style={{
          position: "absolute",
          top: 300,
          left: 64,
          right: 64,
          textAlign: "center",
          transform: `scale(${0.75 + textPop * 0.25}) translateY(${(1 - textPop) * 60}px)`,
          opacity: textPop,
        }}
      >
        <FeaturePill
          text="2D BOAT FISHING"
          bg="rgba(16, 118, 108, 0.9)"
          borderColor="#7BF5DC"
          fontSize={26}
          style={{ marginBottom: 28 }}
        />
        <div
          style={{
            fontSize: 112,
            fontWeight: 900,
            lineHeight: 0.94,
            color: "#FFFFFF",
            textShadow: "0 14px 36px rgba(0,0,0,0.75)",
          }}
        >
          WHAT&apos;S LURKING
          <div
            style={{
              color: THEME.gold,
              textShadow: "0 14px 36px rgba(0,0,0,0.78), 0 0 34px rgba(255, 214, 107, 0.45)",
            }}
          >
            BENEATH?
          </div>
        </div>
      </div>

      {/* White Water-Spray Transition Flash */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          background: "radial-gradient(circle, #FFFFFF 0%, #9CF7EC 60%, transparent 100%)",
          opacity: splashFlash,
          pointerEvents: "none",
        }}
      />
    </AbsoluteFill>
  );
};

const Scene2Biomes: React.FC = () => {
  const frame = useCurrentFrame(); // 0..135 (4.5s -> ~34 frames per biome)
  const { fps } = useVideoConfig();
  const idx = Math.min(3, Math.floor(frame / 34));
  const localF = frame - idx * 34;
  const b = BIOMES[idx];

  const slidePop = spring({ frame: localF, fps, config: { damping: 14, stiffness: 200 } });
  const panX = interpolate(localF, [0, 34], [0, -190]);
  const boatBob = Math.sin(frame * 0.22) * 10;

  return (
    <AbsoluteFill style={{ background: "#0A2B33", fontFamily: THEME.font, overflow: "hidden" }}>
      {/* Scrolling Hand-Painted Gouache Biome Panorama */}
      <img
        src={staticFile(b.img)}
        style={{
          position: "absolute",
          top: 0,
          left: panX,
          height: 1020,
          width: "auto",
          minWidth: 1650,
          objectFit: "cover",
          filter: "saturate(1.16) contrast(1.06)",
        }}
      />

      {/* Deep Split-View Underwater Half */}
      <div
        style={{
          position: "absolute",
          top: 940,
          left: 0,
          right: 0,
          bottom: 0,
          background: "linear-gradient(180deg, #1E8382 0%, #0C4A54 45%, #051F29 100%)",
          boxShadow: "0 -14px 40px rgba(128, 248, 232, 0.35)",
        }}
      />
      <BubblesDecoration seed={idx + 3} count={18} phase={frame / 14} />

      {/* Swimming Fish Silhouettes Underwater */}
      <img
        src={staticFile(`assets/fish/fish_${idx * 2}.png`)}
        style={{
          position: "absolute",
          left: interpolate(localF, [0, 34], [120, 560]),
          top: 1240,
          width: 310,
          filter: "brightness(0.18) drop-shadow(0 0 18px rgba(100,250,230,0.3))",
        }}
      />
      <img
        src={staticFile(`assets/fish/fish_${idx * 2 + 1}.png`)}
        style={{
          position: "absolute",
          right: interpolate(localF, [0, 34], [80, 420]),
          top: 1470,
          width: 260,
          transform: "scaleX(-1)",
          filter: "brightness(0.15)",
        }}
      />

      {/* Bobbing Boat Sailing Smoothly on Waterline */}
      <img
        src={staticFile(b.boat)}
        style={{
          position: "absolute",
          left: "50%",
          top: 790 + boatBob,
          width: 470,
          transform: `translateX(-50%) rotate(${Math.sin(frame * 0.16) * 2.4}deg)`,
          filter: "drop-shadow(0 22px 26px rgba(0,0,0,0.45))",
        }}
      />

      {/* Top Scrim & Bold Kinetic Title */}
      <div
        style={{
          position: "absolute",
          top: 0,
          left: 0,
          right: 0,
          height: 520,
          background: "linear-gradient(180deg, rgba(4, 18, 26, 0.90) 0%, rgba(4, 18, 26, 0.55) 65%, transparent 100%)",
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          paddingTop: 110,
          textAlign: "center",
        }}
      >
        <div
          style={{
            fontSize: 88,
            fontWeight: 900,
            lineHeight: 0.96,
            color: "#FFFFFF",
            textShadow: "0 10px 26px rgba(0,0,0,0.7)",
          }}
        >
          SAIL <span style={{ color: THEME.gold }}>4 PAINTED</span>
          <div>BIOMES</div>
        </div>
      </div>

      {/* Biome Stamp Pill */}
      <div
        style={{
          position: "absolute",
          bottom: 150,
          left: 64,
          right: 64,
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          transform: `scale(${0.82 + slidePop * 0.18})`,
          opacity: slidePop,
        }}
      >
        <div
          style={{
            padding: "22px 46px",
            borderRadius: 28,
            background: "rgba(6, 24, 34, 0.90)",
            border: `4px solid ${b.accent}`,
            boxShadow: "0 20px 48px rgba(0,0,0,0.65)",
            textAlign: "center",
          }}
        >
          <div style={{ fontSize: 52, fontWeight: 900, color: b.accent, letterSpacing: "0.02em" }}>
            {b.name}
          </div>
          <div style={{ fontSize: 28, fontWeight: 700, color: "#EAF7F6", marginTop: 4 }}>
            {b.tag} • {idx + 1} / 4
          </div>
        </div>
      </div>
    </AbsoluteFill>
  );
};

const Scene3ReelDuel: React.FC = () => {
  const frame = useCurrentFrame(); // 0..165 (5.5s)
  const { fps } = useVideoConfig();

  const enter = spring({ frame, fps, config: { damping: 14, stiffness: 150 } });
  const isDuel = frame >= 52;
  const surgePulse = Math.sin(frame * 0.35) * 0.5 + 0.5;
  const tensionPct = isDuel ? 34 + Math.sin(frame * 0.18) * 32 + (frame > 95 ? 16 : 0) : 25;
  const isDanger = tensionPct > 74;
  const shake = isDuel && isDanger ? Math.sin(frame * 2.8) * 9 : 0;

  return (
    <AbsoluteFill
      style={{
        background: "linear-gradient(170deg, #1E1220 0%, #0B3345 48%, #041824 100%)",
        fontFamily: THEME.font,
        overflow: "hidden",
        transform: `translate(${shake}px, ${shake * 0.4}px)`,
      }}
    >
      <BubblesDecoration seed={21} count={20} phase={frame / 12} color="rgba(255, 190, 140, 0.25)" />

      {/* Crimson Danger Pulse Vignette during Surge */}
      {isDuel && isDanger && (
        <div
          style={{
            position: "absolute",
            inset: 0,
            boxShadow: `inset 0 0 180px rgba(255, 72, 52, ${0.42 + surgePulse * 0.3})`,
            pointerEvents: "none",
            zIndex: 40,
          }}
        />
      )}

      {/* Top Kinetic Headline */}
      <div
        style={{
          position: "absolute",
          top: 86,
          left: 52,
          right: 52,
          textAlign: "center",
          transform: `translateY(${(1 - enter) * -50}px)`,
          opacity: enter,
          zIndex: 25,
        }}
      >
        <FeaturePill
          text={isDuel ? "HOLD TO REEL • RELEASE ON SURGE!" : "TIMED STRIKE WINDOW"}
          bg={isDuel ? "linear-gradient(90deg, #C83828, #EA663B)" : "linear-gradient(90deg, #106A82, #1B9DB5)"}
          borderColor={isDuel ? "#FFC3A3" : "#80F3FF"}
          fontSize={24}
          style={{ marginBottom: 20 }}
        />
        <div style={{ fontSize: 96, fontWeight: 900, lineHeight: 0.94, color: "#FFFFFF", textShadow: "0 10px 26px rgba(0,0,0,0.72)" }}>
          {isDuel ? (
            <>
              FEEL EVERY
              <div style={{ color: "#FF8563" }}>SURGE &amp; LEAP</div>
            </>
          ) : (
            <>
              CAST DEEP.
              <div style={{ color: "#5CEEFF" }}>SET THE HOOK!</div>
            </>
          )}
        </div>
      </div>

      {/* 3D Animated Flagship Phone */}
      <div
        style={{
          position: "absolute",
          top: 470,
          left: "50%",
          transform: `translateX(-50%) scale(${0.86 + enter * 0.14})`,
          zIndex: 18,
        }}
      >
        <PhoneMockup
          screenSrc={isDuel ? "screens/02_coral_duel.png" : "screens/03_aiming_sonar.png"}
          width={645}
          tiltDeg={interpolate(frame, [0, 165], [-4.5, 4.2])}
          perspectiveRotateY={interpolate(frame, [0, 165], [10, -10])}
          glowColor={isDuel ? "rgba(255, 112, 82, 0.52)" : "rgba(75, 240, 220, 0.48)"}
        />
      </div>

      {/* Live Animated Tension Meter Overlay Bar at Bottom */}
      <div
        style={{
          position: "absolute",
          left: 72,
          right: 72,
          bottom: 92,
          padding: "24px 30px",
          borderRadius: 28,
          background: "rgba(6, 18, 28, 0.94)",
          border: `3.5px solid ${isDanger ? "#FF624A" : "#48E5A8"}`,
          boxShadow: "0 20px 50px rgba(0,0,0,0.7)",
          zIndex: 35,
        }}
      >
        <div style={{ display: "flex", justifyContent: "space-between", marginBottom: 14 }}>
          <span style={{ fontSize: 28, fontWeight: 900, color: isDanger ? "#FF7A63" : "#62F2B8" }}>
            {isDanger ? "⚠ FISH SURGING — EASE OFF!" : "✓ REELING IN — SAFE ZONE"}
          </span>
          <span style={{ fontSize: 28, fontWeight: 900, color: "#FFD66B" }}>
            {Math.max(1.2, (16.5 - frame * 0.09)).toFixed(1)}m
          </span>
        </div>
        <div
          style={{
            height: 26,
            borderRadius: 99,
            background: "linear-gradient(90deg, #3B82F6 0%, #2EE3A8 26%, #2EE3A8 72%, #FF4C3B 100%)",
            position: "relative",
          }}
        >
          <div
            style={{
              position: "absolute",
              left: `${Math.min(94, Math.max(8, tensionPct))}%`,
              top: -6,
              width: 16,
              height: 38,
              borderRadius: 8,
              background: "#FFFFFF",
              boxShadow: "0 0 18px #FFFFFF",
            }}
          />
        </div>
      </div>
    </AbsoluteFill>
  );
};

const Scene4TrophyMorphs: React.FC = () => {
  const frame = useCurrentFrame(); // 0..135 (4.5s)
  const { fps } = useVideoConfig();
  const burst = spring({ frame, fps, config: { damping: 11, stiffness: 160 } });
  const rot = frame * 0.55;

  const morphs = [
    { label: "GOLDEN MORPH", col: "#FFD66B", delay: 22 },
    { label: "ALBINO", col: "#FFFFFF", delay: 38 },
    { label: "MELANISTIC", col: "#A5B8D0", delay: 54 },
    { label: "DEEP-GLOW", col: "#52FFF0", delay: 70 },
  ];

  return (
    <AbsoluteFill
      style={{
        background: "radial-gradient(circle at 50% 44%, #3D2B10 0%, #0D323A 52%, #05161F 100%)",
        fontFamily: THEME.font,
        overflow: "hidden",
      }}
    >
      {/* Spinning Golden Sunburst */}
      <svg
        width="1080"
        height="1920"
        style={{
          position: "absolute",
          inset: 0,
          transform: `rotate(${rot}deg)`,
          transformOrigin: "540px 1040px",
        }}
      >
        {Array.from({ length: 12 }, (_, i) => {
          const a = (i * 30 * Math.PI) / 180;
          return (
            <line
              key={i}
              x1="540"
              y1="1040"
              x2={540 + Math.cos(a) * 1050}
              y2={1040 + Math.sin(a) * 1050}
              stroke="rgba(255, 214, 107, 0.14)"
              strokeWidth="48"
            />
          );
        })}
      </svg>

      {/* Top Headline */}
      <div
        style={{
          position: "absolute",
          top: 86,
          left: 52,
          right: 52,
          textAlign: "center",
          transform: `scale(${0.8 + burst * 0.2})`,
          zIndex: 25,
        }}
      >
        <FeaturePill
          text="96 REAL SPECIES • 480+ VARIATIONS"
          bg="linear-gradient(90deg, #B87212, #E8A225)"
          borderColor="#FFF0A8"
          fontSize={24}
          style={{ marginBottom: 20 }}
        />
        <div style={{ fontSize: 94, fontWeight: 900, lineHeight: 0.94, color: "#FFFFFF", textShadow: "0 10px 26px rgba(0,0,0,0.75)" }}>
          HUNT RARE
          <div style={{ color: THEME.gold }}>GIANT MORPHS</div>
        </div>
      </div>

      {/* Trophy Phone Showcase */}
      <div
        style={{
          position: "absolute",
          top: 465,
          left: "50%",
          transform: `translateX(-50%) scale(${0.75 + burst * 0.25})`,
          zIndex: 18,
        }}
      >
        <PhoneMockup
          screenSrc={frame < 75 ? "screens/04_trophy_catch.png" : "screens/05_fishpedia.png"}
          width={635}
          tiltDeg={Math.sin(frame * 0.06) * 2.8}
          glowColor="rgba(255, 214, 107, 0.56)"
        />
      </div>

      {/* Animated Popping Morph Pills Bottom */}
      <div
        style={{
          position: "absolute",
          bottom: 92,
          left: 48,
          right: 48,
          display: "flex",
          flexWrap: "wrap",
          justifyContent: "center",
          gap: 16,
          zIndex: 30,
        }}
      >
        {morphs.map((m, i) => {
          const p = spring({ frame: frame - m.delay, fps, config: { damping: 12, stiffness: 190 } });
          return (
            <div key={i} style={{ transform: `scale(${p})`, opacity: p }}>
              <FeaturePill text={`★ ${m.label}`} color={m.col} borderColor={m.col} fontSize={23} />
            </div>
          );
        })}
      </div>
    </AbsoluteFill>
  );
};

const Scene5AquariumHarbor: React.FC = () => {
  const frame = useCurrentFrame(); // 0..135 (4.5s)
  const { fps } = useVideoConfig();
  const showHarbor = frame >= 68;
  const pop = spring({ frame: showHarbor ? frame - 68 : frame, fps, config: { damping: 14, stiffness: 170 } });

  return (
    <AbsoluteFill
      style={{
        background: showHarbor
          ? "linear-gradient(180deg, #2D1C0E 0%, #11353B 52%, #05171F 100%)"
          : "linear-gradient(180deg, #07334A 0%, #0E5D70 50%, #041E2E 100%)",
        fontFamily: THEME.font,
        overflow: "hidden",
      }}
    >
      <BubblesDecoration seed={33} count={24} phase={frame / 14} />

      <div
        style={{
          position: "absolute",
          top: 86,
          left: 52,
          right: 52,
          textAlign: "center",
          transform: `translateY(${(1 - pop) * 40}px)`,
          opacity: pop,
          zIndex: 25,
        }}
      >
        <FeaturePill
          text={showHarbor ? "ZERO GACHA • TRANSPARENT UPGRADES" : "INTERACTIVE TROPHY TANK"}
          bg={showHarbor ? "linear-gradient(90deg,#A65A14,#DA8524)" : "linear-gradient(90deg,#0E718A,#1DA8C4)"}
          borderColor={showHarbor ? "#FFE49E" : "#96F3FF"}
          fontSize={23}
          style={{ marginBottom: 20 }}
        />
        <div style={{ fontSize: 94, fontWeight: 900, lineHeight: 0.94, color: "#FFFFFF", textShadow: "0 10px 26px rgba(0,0,0,0.72)" }}>
          {showHarbor ? (
            <>
              DOCK, SELL &amp;
              <div style={{ color: THEME.gold }}>+20% BONUS</div>
            </>
          ) : (
            <>
              YOUR LIVE
              <div style={{ color: "#76F1FF" }}>AQUARIUM</div>
            </>
          )}
        </div>
      </div>

      <div
        style={{
          position: "absolute",
          top: 465,
          left: "50%",
          transform: `translateX(-50%) scale(${0.86 + pop * 0.14})`,
          zIndex: 18,
        }}
      >
        <PhoneMockup
          screenSrc={showHarbor ? "screens/07_harbor_pier.png" : "screens/06_aquarium.png"}
          width={640}
          tiltDeg={showHarbor ? -3 : 3}
          glowColor={showHarbor ? "rgba(255, 196, 94, 0.5)" : "rgba(92, 230, 255, 0.5)"}
        />
      </div>

      {showHarbor && (
        <img
          src={staticFile("assets/boats/boat_3.png")}
          style={{
            position: "absolute",
            left: interpolate(frame - 68, [0, 67], [-120, 70], { extrapolateLeft: "clamp" }),
            bottom: 110,
            width: 390,
            zIndex: 30,
            filter: "drop-shadow(0 24px 32px rgba(0,0,0,0.72))",
          }}
        />
      )}
    </AbsoluteFill>
  );
};

const Scene6NightCalm: React.FC = () => {
  const frame = useCurrentFrame(); // 0..105 (3.5s)
  const fade = interpolate(frame, [0, 18], [0, 1], { extrapolateRight: "clamp" });
  const zoom = interpolate(frame, [0, 105], [1.0, 1.07]);

  return (
    <AbsoluteFill
      style={{
        background: "linear-gradient(180deg, #09132B 0%, #0E2744 55%, #051120 100%)",
        fontFamily: THEME.font,
        overflow: "hidden",
        opacity: fade,
      }}
    >
      <div
        style={{
          position: "absolute",
          top: 90,
          left: 52,
          right: 52,
          textAlign: "center",
          zIndex: 25,
        }}
      >
        <FeaturePill
          text="NATURAL SOUNDSCAPE • PLAY OFFLINE"
          bg="rgba(22, 42, 82, 0.9)"
          borderColor="#9AC2FF"
          fontSize={23}
          style={{ marginBottom: 20 }}
        />
        <div style={{ fontSize: 92, fontWeight: 900, lineHeight: 0.95, color: "#FFFFFF", textShadow: "0 10px 26px rgba(0,0,0,0.75)" }}>
          RELAX UNDER
          <div style={{ color: "#FFD66B" }}>STARLIT SKIES</div>
        </div>
      </div>

      <div
        style={{
          position: "absolute",
          top: 470,
          left: "50%",
          transform: `translateX(-50%) scale(${zoom})`,
          zIndex: 18,
        }}
      >
        <PhoneMockup
          screenSrc="screens/08_night_harbor.png"
          width={645}
          tiltDeg={0}
          glowColor="rgba(255, 206, 112, 0.48)"
        />
      </div>
    </AbsoluteFill>
  );
};

const Scene7EndCTA: React.FC = () => {
  const frame = useCurrentFrame(); // 0..135 (4.5s)
  const { fps } = useVideoConfig();
  const iconPop = spring({ frame: frame - 4, fps, config: { damping: 12, stiffness: 155 } });
  const textPop = spring({ frame: frame - 16, fps, config: { damping: 14, stiffness: 155 } });
  const ctaPop = spring({ frame: frame - 30, fps, config: { damping: 12, stiffness: 170 } });
  const pulse = 1 + Math.sin(frame * 0.22) * 0.035;

  return (
    <AbsoluteFill
      style={{
        background: "#071E26",
        fontFamily: THEME.font,
        overflow: "hidden",
      }}
    >
      <img
        src={staticFile("assets/ui/title_splash_bg.png")}
        style={{
          position: "absolute",
          inset: 0,
          width: "100%",
          height: "100%",
          objectFit: "cover",
          filter: "blur(6px) brightness(0.48) saturate(1.2)",
          transform: `scale(${interpolate(frame, [0, 135], [1.06, 1.15])})`,
        }}
      />
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "radial-gradient(circle at 50% 42%, rgba(255, 214, 107, 0.22) 0%, rgba(5, 22, 30, 0.82) 65%, rgba(3, 12, 18, 0.96) 100%)",
        }}
      />
      <BubblesDecoration seed={77} count={20} phase={frame / 16} />

      <div
        style={{
          position: "absolute",
          inset: 0,
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          justifyContent: "center",
          padding: "0 64px",
          textAlign: "center",
          gap: 32,
        }}
      >
        {/* App Icon with Rounded Play Store Squircle */}
        <div
          style={{
            width: 320,
            height: 320,
            borderRadius: 72,
            overflow: "hidden",
            border: "6px solid rgba(255, 240, 195, 0.72)",
            boxShadow: "0 34px 80px rgba(0,0,0,0.72), 0 0 80px rgba(255, 214, 107, 0.42)",
            transform: `scale(${iconPop})`,
          }}
        >
          <img
            src={staticFile("assets/icons/icon_512.png")}
            style={{ width: "112%", height: "112%", marginLeft: "-6%", marginTop: "-6%", objectFit: "cover" }}
          />
        </div>

        {/* Game Title */}
        <div style={{ transform: `translateY(${(1 - textPop) * 35}px)`, opacity: textPop }}>
          <div
            style={{
              fontSize: 108,
              fontWeight: 900,
              lineHeight: 0.92,
              background: "linear-gradient(180deg, #FFFFFF 0%, #FFF3C4 50%, #FFD05B 100%)",
              WebkitBackgroundClip: "text",
              WebkitTextFillColor: "transparent",
              filter: "drop-shadow(0 10px 24px rgba(0,0,0,0.7))",
            }}
          >
            WILD WATERS
          </div>
          <div
            style={{
              fontSize: 38,
              fontWeight: 900,
              color: "#7AF5DC",
              letterSpacing: "0.14em",
              marginTop: 12,
            }}
          >
            2D BOAT FISHING
          </div>
        </div>

        {/* Play Store CTA Button */}
        <div
          style={{
            transform: `scale(${ctaPop * pulse})`,
            opacity: ctaPop,
            marginTop: 14,
          }}
        >
          <div
            style={{
              padding: "28px 66px",
              borderRadius: 999,
              background: "linear-gradient(180deg, #32E0B0 0%, #149A7E 100%)",
              border: "4px solid #C8FFF0",
              boxShadow: "0 20px 50px rgba(20, 154, 126, 0.65)",
              fontSize: 42,
              fontWeight: 900,
              color: "#05221D",
              letterSpacing: "0.05em",
            }}
          >
            GET IT ON GOOGLE PLAY
          </div>
          <div style={{ fontSize: 28, fontWeight: 700, color: "#EBF9F6", marginTop: 18 }}>
            FREE TO PLAY • OFFLINE READY
          </div>
        </div>

        {/* Official F7 Developer Brand Lockup */}
        <F7BrandLockup scale={1.15} style={{ marginTop: 34, opacity: ctaPop }} />
      </div>
    </AbsoluteFill>
  );
};

export const PromoPortrait: React.FC = () => {
  return (
    <AbsoluteFill style={{ background: "#051822" }}>
      <FontLoader />
      <Audio src={staticFile("audio/promo_soundscape.wav")} />

      <Sequence from={0} durationInFrames={90}>
        <Scene1Hook />
      </Sequence>
      <Sequence from={90} durationInFrames={135}>
        <Scene2Biomes />
      </Sequence>
      <Sequence from={225} durationInFrames={165}>
        <Scene3ReelDuel />
      </Sequence>
      <Sequence from={390} durationInFrames={135}>
        <Scene4TrophyMorphs />
      </Sequence>
      <Sequence from={525} durationInFrames={135}>
        <Scene5AquariumHarbor />
      </Sequence>
      <Sequence from={660} durationInFrames={105}>
        <Scene6NightCalm />
      </Sequence>
      <Sequence from={765} durationInFrames={135}>
        <Scene7EndCTA />
      </Sequence>
    </AbsoluteFill>
  );
};
