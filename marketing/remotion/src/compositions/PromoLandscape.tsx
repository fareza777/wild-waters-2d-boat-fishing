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
 * PREMIUM FULL-HOOK LANDSCAPE TRAILER (1920x1080, 30fps, 900 frames = 30.0s)
 * Dedicated Widescreen 16:9 Google Play Promo Video & YouTube Trailer.
 * Strictly ZERO musical instruments — synced to promo_soundscape.wav.
 */

const BIOMES = [
  { name: "EMERALD RIVER", tag: "Freshwater Current & Wooden Bridges", img: "assets/biomes/biome_river.png", boat: "assets/boats/boat_0.png", accent: "#6FF2C9" },
  { name: "MISTY PINE LAKE", tag: "Deep Alpine Waters & Morning Mist", img: "assets/biomes/biome_lake.png", boat: "assets/boats/boat_1.png", accent: "#8BE4FF" },
  { name: "MANGROVE ESTUARY", tag: "Brackish Roots & Tidal Channels", img: "assets/biomes/biome_mangrove.png", boat: "assets/boats/boat_2.png", accent: "#F2D172" },
  { name: "TROPICAL CORAL COAST", tag: "Turquoise Reefs & Deep Drop-Off", img: "assets/biomes/biome_coral.png", boat: "assets/boats/boat_3.png", accent: "#FF9F7A" },
];

const LScene1Hook: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const pop = spring({ frame: frame - 6, fps, config: { damping: 12, stiffness: 170 } });
  const sonar = interpolate(frame, [12, 52], [0.1, 2.5], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  const sonarOp = interpolate(frame, [12, 30, 52], [0, 0.85, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  const shadowX = interpolate(frame, [24, 68], [-580, 2150], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  const flash = interpolate(frame, [52, 58, 72], [0, 0.9, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  const shake = frame >= 52 && frame <= 66 ? Math.sin(frame * 3.1) * 14 : 0;

  return (
    <AbsoluteFill
      style={{
        background: "radial-gradient(circle at 50% 35%, #125060 0%, #051B26 68%, #020D14 100%)",
        fontFamily: THEME.font,
        transform: `translate(${shake}px, ${shake * 0.4}px)`,
      }}
    >
      <BubblesDecoration seed={9} count={32} phase={frame / 16} color="rgba(120,245,232,0.34)" />
      <svg width="1920" height="1080" style={{ position: "absolute", inset: 0 }}>
        <circle cx="960" cy="560" r={240 * sonar} fill="none" stroke="#4BF0DC" strokeWidth="8" opacity={sonarOp} />
        <circle cx="960" cy="560" r={150 * sonar} fill="none" stroke="#FFD66B" strokeWidth="5" strokeDasharray="24 18" opacity={sonarOp} />
      </svg>

      <img
        src={staticFile("assets/fish/fish_8.png")}
        style={{
          position: "absolute",
          left: shadowX,
          top: 500 + Math.sin(frame * 0.22) * 28,
          width: 780,
          filter: "brightness(0.06) drop-shadow(0 0 42px rgba(75,240,220,0.6))",
        }}
      />

      {frame >= 50 && (
        <img
          src={staticFile("assets/fish/fish_0.png")}
          style={{
            position: "absolute",
            right: 140,
            top: interpolate(frame, [50, 74], [820, 240], { extrapolateRight: "clamp" }),
            width: 680,
            transform: `rotate(${interpolate(frame, [50, 82], [-26, 8])}deg) scaleX(-1)`,
            filter: "drop-shadow(0 28px 42px rgba(0,0,0,0.75)) saturate(1.22)",
          }}
        />
      )}

      <div
        style={{
          position: "absolute",
          left: 120,
          top: "50%",
          transform: `translateY(-50%) scale(${0.8 + pop * 0.2})`,
          opacity: pop,
          maxWidth: 1080,
        }}
      >
        <FeaturePill
          text="WILD WATERS • 2D BOAT FISHING"
          bg="rgba(16, 118, 108, 0.92)"
          borderColor="#7BF5DC"
          fontSize={24}
          style={{ marginBottom: 26 }}
        />
        <div style={{ fontSize: 124, fontWeight: 900, lineHeight: 0.92, color: "#FFFFFF", textShadow: "0 14px 36px rgba(0,0,0,0.75)" }}>
          WHAT&apos;S LURKING
          <div style={{ color: THEME.gold }}>BENEATH?</div>
        </div>
      </div>

      <div
        style={{
          position: "absolute",
          inset: 0,
          background: "radial-gradient(circle, #FFFFFF 0%, #9CF7EC 60%, transparent 100%)",
          opacity: flash,
          pointerEvents: "none",
        }}
      />
    </AbsoluteFill>
  );
};

const LScene2Biomes: React.FC = () => {
  const frame = useCurrentFrame(); // 0..135
  const { fps } = useVideoConfig();
  const idx = Math.min(3, Math.floor(frame / 34));
  const localF = frame - idx * 34;
  const b = BIOMES[idx];
  const pop = spring({ frame: localF, fps, config: { damping: 14, stiffness: 190 } });
  const panX = interpolate(localF, [0, 34], [0, -240]);

  return (
    <AbsoluteFill style={{ background: "#0A2B33", fontFamily: THEME.font, overflow: "hidden" }}>
      {/* True Panoramic Widescreen Hand-Painted Gouache Biome */}
      <img
        src={staticFile(b.img)}
        style={{
          position: "absolute",
          top: 0,
          left: panX,
          width: 2240,
          height: 670,
          objectFit: "cover",
          filter: "saturate(1.16) contrast(1.06)",
        }}
      />
      {/* Crystal Split-View Underwater Half */}
      <div
        style={{
          position: "absolute",
          top: 635,
          left: 0,
          right: 0,
          bottom: 0,
          background: "linear-gradient(180deg, #1E8382 0%, #0C4A54 45%, #051F29 100%)",
          boxShadow: "0 -14px 38px rgba(128,248,232,0.35)",
        }}
      />
      <BubblesDecoration seed={idx + 12} count={24} phase={frame / 14} />

      <img
        src={staticFile(`assets/fish/fish_${idx * 2}.png`)}
        style={{
          position: "absolute",
          left: interpolate(localF, [0, 34], [240, 880]),
          top: 760,
          width: 280,
          filter: "brightness(0.18)",
        }}
      />
      <img
        src={staticFile(`assets/fish/fish_${idx * 2 + 1}.png`)}
        style={{
          position: "absolute",
          right: interpolate(localF, [0, 34], [180, 740]),
          top: 840,
          width: 230,
          transform: "scaleX(-1)",
          filter: "brightness(0.16)",
        }}
      />

      {/* Boat Sailing Across Panoramic Waterline */}
      <img
        src={staticFile(b.boat)}
        style={{
          position: "absolute",
          left: interpolate(localF, [0, 34], [820, 1080]),
          top: 470 + Math.sin(frame * 0.22) * 8,
          width: 480,
          transform: `rotate(${Math.sin(frame * 0.16) * 2.2}deg)`,
          filter: "drop-shadow(0 20px 26px rgba(0,0,0,0.48))",
        }}
      />

      {/* Left Cinematic Banner Overlay */}
      <div
        style={{
          position: "absolute",
          left: 0,
          top: 0,
          bottom: 0,
          width: 960,
          background: "linear-gradient(90deg, rgba(4, 18, 26, 0.90) 0%, rgba(4, 18, 26, 0.65) 60%, transparent 100%)",
          padding: "110px 90px",
          display: "flex",
          flexDirection: "column",
          justifyContent: "space-between",
        }}
      >
        <div>
          <FeaturePill text={`BIOME ${idx + 1} OF 4`} borderColor={b.accent} color={b.accent} fontSize={22} />
          <div style={{ fontSize: 98, fontWeight: 900, lineHeight: 0.94, color: "#FFFFFF", marginTop: 24, textShadow: "0 10px 26px rgba(0,0,0,0.75)" }}>
            SAIL <span style={{ color: THEME.gold }}>4 PAINTED</span>
            <div>WORLDS</div>
          </div>
        </div>

        <div style={{ transform: `translateX(${(1 - pop) * -40}px)`, opacity: pop }}>
          <div style={{ fontSize: 56, fontWeight: 900, color: b.accent }}>{b.name}</div>
          <div style={{ fontSize: 30, fontWeight: 700, color: "#E4F6F4", marginTop: 6 }}>{b.tag}</div>
        </div>
      </div>
    </AbsoluteFill>
  );
};

const LScene3ReelDuel: React.FC = () => {
  const frame = useCurrentFrame(); // 0..165
  const { fps } = useVideoConfig();
  const enter = spring({ frame, fps, config: { damping: 14, stiffness: 150 } });
  const isDuel = frame >= 52;
  const tensionPct = isDuel ? 34 + Math.sin(frame * 0.18) * 32 + (frame > 95 ? 16 : 0) : 25;
  const isDanger = tensionPct > 74;
  const shake = isDuel && isDanger ? Math.sin(frame * 2.8) * 8 : 0;

  return (
    <AbsoluteFill
      style={{
        background: "linear-gradient(125deg, #1F1220 0%, #0B364A 52%, #041824 100%)",
        fontFamily: THEME.font,
        overflow: "hidden",
        transform: `translate(${shake}px, ${shake * 0.35}px)`,
      }}
    >
      <BubblesDecoration seed={41} count={24} phase={frame / 12} />
      {isDuel && isDanger && (
        <div
          style={{
            position: "absolute",
            inset: 0,
            boxShadow: "inset 0 0 180px rgba(255, 72, 52, 0.55)",
            pointerEvents: "none",
            zIndex: 40,
          }}
        />
      )}

      {/* Left Widescreen Typography + Live Tension HUD */}
      <div
        style={{
          position: "absolute",
          left: 110,
          top: "50%",
          transform: `translateY(-50%) translateX(${(1 - enter) * -60}px)`,
          opacity: enter,
          width: 980,
          zIndex: 25,
        }}
      >
        <FeaturePill
          text={isDuel ? "SKILL-BASED REEL PHYSICS" : "SONAR SCAN & STRIKE"}
          bg={isDuel ? "linear-gradient(90deg, #C83828, #EA663B)" : "linear-gradient(90deg, #0E6E8A, #1B9DB5)"}
          borderColor={isDuel ? "#FFC3A3" : "#80F3FF"}
          fontSize={24}
          style={{ marginBottom: 24 }}
        />
        <div style={{ fontSize: 108, fontWeight: 900, lineHeight: 0.93, color: "#FFFFFF", textShadow: "0 12px 30px rgba(0,0,0,0.72)" }}>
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
        <div style={{ fontSize: 34, fontWeight: 700, color: "#E1F5F4", marginTop: 22, maxWidth: 820 }}>
          Hold to reel in, release on surges, and counter dramatic aerial leaps!
        </div>

        {/* Live Tension Gauge */}
        <div
          style={{
            marginTop: 42,
            width: 780,
            padding: "24px 30px",
            borderRadius: 26,
            background: "rgba(6, 18, 28, 0.92)",
            border: `3.5px solid ${isDanger ? "#FF624A" : "#48E5A8"}`,
            boxShadow: "0 18px 46px rgba(0,0,0,0.62)",
          }}
        >
          <div style={{ display: "flex", justifyContent: "space-between", marginBottom: 14 }}>
            <span style={{ fontSize: 26, fontWeight: 900, color: isDanger ? "#FF7A63" : "#62F2B8" }}>
              {isDanger ? "⚠ FISH SURGING — EASE OFF!" : "✓ REELING IN — SAFE ZONE"}
            </span>
            <span style={{ fontSize: 26, fontWeight: 900, color: "#FFD66B" }}>
              {Math.max(1.2, 16.5 - frame * 0.09).toFixed(1)}m
            </span>
          </div>
          <div
            style={{
              height: 24,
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
                height: 36,
                borderRadius: 8,
                background: "#FFFFFF",
                boxShadow: "0 0 16px #FFFFFF",
              }}
            />
          </div>
        </div>
      </div>

      {/* Right 3D Flagship Phone + Pop-Out Fish */}
      <div
        style={{
          position: "absolute",
          right: 175,
          top: "50%",
          transform: `translateY(-50%) scale(${0.86 + enter * 0.14})`,
          zIndex: 20,
        }}
      >
        <PhoneMockup
          screenSrc={isDuel ? "screens/02_coral_duel.png" : "screens/03_aiming_sonar.png"}
          width={490}
          tiltDeg={interpolate(frame, [0, 165], [4.5, -3.5])}
          perspectiveRotateY={interpolate(frame, [0, 165], [-12, 8])}
          glowColor={isDuel ? "rgba(255, 112, 82, 0.54)" : "rgba(75, 240, 220, 0.48)"}
        />
      </div>
      <img
        src={staticFile("assets/fish/fish_8.png")}
        style={{
          position: "absolute",
          right: 30,
          bottom: 40,
          width: 340,
          transform: "rotate(-18deg) scaleX(-1)",
          filter: "drop-shadow(0 20px 30px rgba(0,0,0,0.72))",
          zIndex: 28,
        }}
      />
    </AbsoluteFill>
  );
};

const LScene4TrophyMorphs: React.FC = () => {
  const frame = useCurrentFrame(); // 0..135
  const { fps } = useVideoConfig();
  const burst = spring({ frame, fps, config: { damping: 12, stiffness: 165 } });
  const morphs = [
    { label: "GOLDEN MORPH", col: "#FFD66B", delay: 18 },
    { label: "ALBINO", col: "#FFFFFF", delay: 32 },
    { label: "MELANISTIC", col: "#A5B8D0", delay: 46 },
    { label: "DEEP-GLOW", col: "#52FFF0", delay: 60 },
  ];

  return (
    <AbsoluteFill
      style={{
        background: "radial-gradient(circle at 30% 50%, #3E2B10 0%, #0D323A 54%, #05161F 100%)",
        fontFamily: THEME.font,
        overflow: "hidden",
      }}
    >
      <BubblesDecoration seed={51} count={24} phase={frame / 15} />

      {/* Left Dual Phone Showcase (Trophy + Fishpedia) */}
      <div
        style={{
          position: "absolute",
          left: 110,
          top: "50%",
          transform: `translateY(-50%) scale(${0.8 + burst * 0.2})`,
          display: "flex",
          gap: 36,
          zIndex: 20,
        }}
      >
        <PhoneMockup screenSrc="screens/04_trophy_catch.png" width={400} tiltDeg={-4} glowColor="rgba(255,214,107,0.55)" />
        <PhoneMockup
          screenSrc="screens/05_fishpedia.png"
          width={400}
          tiltDeg={4}
          glowColor="rgba(107,242,179,0.45)"
          style={{ marginTop: 48 }}
        />
      </div>

      {/* Right Text & Morph Badges */}
      <div
        style={{
          position: "absolute",
          right: 100,
          top: "50%",
          transform: "translateY(-50%)",
          width: 780,
          zIndex: 25,
        }}
      >
        <FeaturePill
          text="480+ NATURAL VARIATIONS"
          bg="linear-gradient(90deg, #B87212, #E8A225)"
          borderColor="#FFF0A8"
          fontSize={23}
          style={{ marginBottom: 24 }}
        />
        <div style={{ fontSize: 100, fontWeight: 900, lineHeight: 0.94, color: "#FFFFFF", textShadow: "0 12px 28px rgba(0,0,0,0.75)" }}>
          96 SPECIES.
          <div style={{ color: THEME.gold }}>RARE MORPHS.</div>
        </div>
        <div style={{ fontSize: 32, fontWeight: 700, color: "#E4F6F4", marginTop: 22 }}>
          Real marine biology, Trophy &amp; Giant records, and shareable catch cards!
        </div>
        <div style={{ display: "flex", flexWrap: "wrap", gap: 16, marginTop: 34 }}>
          {morphs.map((m, i) => {
            const p = spring({ frame: frame - m.delay, fps, config: { damping: 12, stiffness: 190 } });
            return (
              <div key={i} style={{ transform: `scale(${p})`, opacity: p }}>
                <FeaturePill text={`★ ${m.label}`} color={m.col} borderColor={m.col} fontSize={22} />
              </div>
            );
          })}
        </div>
      </div>
    </AbsoluteFill>
  );
};

const LScene5AquariumHarbor: React.FC = () => {
  const frame = useCurrentFrame(); // 0..135
  const { fps } = useVideoConfig();
  const pop = spring({ frame, fps, config: { damping: 13, stiffness: 160 } });

  return (
    <AbsoluteFill
      style={{
        background: "linear-gradient(135deg, #09354A 0%, #104E5C 48%, #1E281C 100%)",
        fontFamily: THEME.font,
        overflow: "hidden",
      }}
    >
      <BubblesDecoration seed={62} count={24} phase={frame / 14} />

      <div
        style={{
          position: "absolute",
          left: 110,
          top: "50%",
          transform: `translateY(-50%) translateX(${(1 - pop) * -50}px)`,
          opacity: pop,
          width: 780,
          zIndex: 25,
        }}
      >
        <FeaturePill
          text="ZERO GACHA • FAIR UPGRADES"
          bg="linear-gradient(90deg, #A65A14, #DA8524)"
          borderColor="#FFE49E"
          fontSize={23}
          style={{ marginBottom: 24 }}
        />
        <div style={{ fontSize: 98, fontWeight: 900, lineHeight: 0.94, color: "#FFFFFF", textShadow: "0 12px 28px rgba(0,0,0,0.72)" }}>
          COLLECT, DOCK
          <div style={{ color: "#76F1FF" }}>&amp; UPGRADE</div>
        </div>
        <div style={{ fontSize: 32, fontWeight: 700, color: "#E6F7F6", marginTop: 22 }}>
          Showcase trophies in your interactive Live Aquarium, then sell at the Harbor Pier for +20% bonus coins!
        </div>
        <div style={{ display: "flex", gap: 16, marginTop: 34 }}>
          <FeaturePill text="LIVE AQUARIUM" color="#8FF2FF" borderColor="#5CE6FF" fontSize={22} />
          <FeaturePill text="+20% PIER BONUS" color="#FFD66B" borderColor="#FFD66B" fontSize={22} />
        </div>
      </div>

      {/* Right Dual Phones: Aquarium + Harbor Pier */}
      <div
        style={{
          position: "absolute",
          right: 110,
          top: "50%",
          transform: `translateY(-50%) scale(${0.84 + pop * 0.16})`,
          display: "flex",
          gap: 36,
          zIndex: 20,
        }}
      >
        <PhoneMockup screenSrc="screens/06_aquarium.png" width={400} tiltDeg={-3} glowColor="rgba(92,230,255,0.5)" />
        <PhoneMockup
          screenSrc="screens/07_harbor_pier.png"
          width={400}
          tiltDeg={3}
          glowColor="rgba(255,196,94,0.5)"
          style={{ marginTop: 46 }}
        />
      </div>
    </AbsoluteFill>
  );
};

const LScene6NightCalm: React.FC = () => {
  const frame = useCurrentFrame(); // 0..105
  const fade = interpolate(frame, [0, 18], [0, 1], { extrapolateRight: "clamp" });

  return (
    <AbsoluteFill
      style={{
        background: "linear-gradient(135deg, #09132B 0%, #0E2744 55%, #051120 100%)",
        fontFamily: THEME.font,
        opacity: fade,
      }}
    >
      <div
        style={{
          position: "absolute",
          left: 120,
          top: "50%",
          transform: "translateY(-50%)",
          width: 920,
          zIndex: 25,
        }}
      >
        <FeaturePill
          text="PURE NATURAL SOUNDSCAPE • OFFLINE READY"
          bg="rgba(22, 42, 82, 0.92)"
          borderColor="#9AC2FF"
          fontSize={22}
          style={{ marginBottom: 24 }}
        />
        <div style={{ fontSize: 104, fontWeight: 900, lineHeight: 0.94, color: "#FFFFFF", textShadow: "0 12px 28px rgba(0,0,0,0.75)" }}>
          ZERO NOISE.
          <div style={{ color: "#FFD66B" }}>PURE NATURE.</div>
        </div>
        <div style={{ fontSize: 34, fontWeight: 700, color: "#DCEBFF", marginTop: 22 }}>
          Day-to-Night skies, gentle river waves, glowing brass lanterns &amp; offline fish traps.
        </div>
      </div>

      <div
        style={{
          position: "absolute",
          right: 200,
          top: "50%",
          transform: `translateY(-50%) scale(${interpolate(frame, [0, 105], [0.98, 1.05])})`,
          zIndex: 20,
        }}
      >
        <PhoneMockup screenSrc="screens/08_night_harbor.png" width={480} tiltDeg={2} glowColor="rgba(255,206,112,0.5)" />
      </div>
    </AbsoluteFill>
  );
};

const LScene7EndCTA: React.FC = () => {
  const frame = useCurrentFrame(); // 0..135
  const { fps } = useVideoConfig();
  const iconPop = spring({ frame: frame - 4, fps, config: { damping: 12, stiffness: 155 } });
  const textPop = spring({ frame: frame - 16, fps, config: { damping: 14, stiffness: 155 } });
  const ctaPop = spring({ frame: frame - 28, fps, config: { damping: 12, stiffness: 170 } });
  const pulse = 1 + Math.sin(frame * 0.22) * 0.03;

  return (
    <AbsoluteFill style={{ background: "#071E26", fontFamily: THEME.font, overflow: "hidden" }}>
      <img
        src={staticFile("assets/ui/title_splash_bg.png")}
        style={{
          position: "absolute",
          inset: 0,
          width: "100%",
          height: "100%",
          objectFit: "cover",
          filter: "blur(5px) brightness(0.48) saturate(1.2)",
          transform: `scale(${interpolate(frame, [0, 135], [1.04, 1.12])})`,
        }}
      />
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "radial-gradient(circle at 50% 45%, rgba(255,214,107,0.22) 0%, rgba(5,22,30,0.82) 65%, rgba(3,12,18,0.96) 100%)",
        }}
      />
      <BubblesDecoration seed={88} count={22} phase={frame / 16} />

      <div
        style={{
          position: "absolute",
          inset: 0,
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
          gap: 88,
          padding: "0 110px",
        }}
      >
        {/* Left Squircle App Icon */}
        <div
          style={{
            width: 390,
            height: 390,
            borderRadius: 86,
            overflow: "hidden",
            border: "7px solid rgba(255, 240, 195, 0.78)",
            boxShadow: "0 36px 86px rgba(0,0,0,0.74), 0 0 90px rgba(255,214,107,0.44)",
            transform: `scale(${iconPop})`,
            flexShrink: 0,
          }}
        >
          <img
            src={staticFile("assets/icons/icon_512.png")}
            style={{ width: "112%", height: "112%", marginLeft: "-6%", marginTop: "-6%", objectFit: "cover" }}
          />
        </div>

        {/* Right Title + Play Store CTA + F7 Brand Lockup */}
        <div style={{ display: "flex", flexDirection: "column", alignItems: "flex-start", gap: 22 }}>
          <div style={{ transform: `translateY(${(1 - textPop) * 30}px)`, opacity: textPop }}>
            <div
              style={{
                fontSize: 122,
                fontWeight: 900,
                lineHeight: 0.90,
                background: "linear-gradient(180deg, #FFFFFF 0%, #FFF3C4 50%, #FFD05B 100%)",
                WebkitBackgroundClip: "text",
                WebkitTextFillColor: "transparent",
                filter: "drop-shadow(0 10px 24px rgba(0,0,0,0.7))",
              }}
            >
              WILD WATERS
            </div>
            <div style={{ fontSize: 40, fontWeight: 900, color: "#7AF5DC", letterSpacing: "0.14em", marginTop: 10 }}>
              2D BOAT FISHING
            </div>
          </div>

          <div style={{ display: "flex", alignItems: "center", gap: 28, marginTop: 14, transform: `scale(${ctaPop * pulse})`, opacity: ctaPop }}>
            <div
              style={{
                padding: "24px 56px",
                borderRadius: 999,
                background: "linear-gradient(180deg, #32E0B0 0%, #149A7E 100%)",
                border: "4px solid #C8FFF0",
                boxShadow: "0 20px 50px rgba(20, 154, 126, 0.65)",
                fontSize: 38,
                fontWeight: 900,
                color: "#05221D",
                letterSpacing: "0.05em",
              }}
            >
              GET IT ON GOOGLE PLAY
            </div>
            <F7BrandLockup scale={1.08} />
          </div>

          <div style={{ fontSize: 28, fontWeight: 700, color: "#EBF9F6", opacity: ctaPop }}>
            FREE TO PLAY • 96 REAL SPECIES • 100% OFFLINE READY
          </div>
        </div>
      </div>
    </AbsoluteFill>
  );
};

export const PromoLandscape: React.FC = () => {
  return (
    <AbsoluteFill style={{ background: "#051822" }}>
      <FontLoader />
      <Audio src={staticFile("audio/promo_soundscape.wav")} />

      <Sequence from={0} durationInFrames={90}>
        <LScene1Hook />
      </Sequence>
      <Sequence from={90} durationInFrames={135}>
        <LScene2Biomes />
      </Sequence>
      <Sequence from={225} durationInFrames={165}>
        <LScene3ReelDuel />
      </Sequence>
      <Sequence from={390} durationInFrames={135}>
        <LScene4TrophyMorphs />
      </Sequence>
      <Sequence from={525} durationInFrames={135}>
        <LScene5AquariumHarbor />
      </Sequence>
      <Sequence from={660} durationInFrames={105}>
        <LScene6NightCalm />
      </Sequence>
      <Sequence from={765} durationInFrames={135}>
        <LScene7EndCTA />
      </Sequence>
    </AbsoluteFill>
  );
};
