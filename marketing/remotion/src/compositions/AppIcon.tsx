import React from "react";
import { AbsoluteFill, staticFile } from "remotion";
import { FontLoader } from "../components/DesignSystem";

/**
 * Play Store Hero App Icon Master (1024x1024 -> downscaled to exact 512x512 RGB PNG).
 * Focuses cleanly on the hand-painted leaping Rainbow Trout + Glowing Lantern Wooden Boat
 * with studio contrast, sunlit golden bloom, underwater emerald depth, and zero unreadable tiny text.
 */
export const AppIcon1024: React.FC = () => {
  return (
    <AbsoluteFill
      style={{
        background: "#0B353C",
        overflow: "hidden",
      }}
    >
      <FontLoader />
      {/* Base Gouache Painting zoomed & framed for instant 48dp Play Store pop */}
      <img
        src={staticFile("assets/icons/icon_512.png")}
        style={{
          position: "absolute",
          width: "114%",
          height: "114%",
          left: "-7%",
          top: "-9%",
          objectFit: "cover",
          filter: "contrast(1.10) saturate(1.16) brightness(1.03)",
        }}
      />

      {/* Warm Golden Sunburst Bloom from top center */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "radial-gradient(circle at 50% 18%, rgba(255, 224, 130, 0.34) 0%, rgba(255, 198, 92, 0.08) 42%, rgba(0, 0, 0, 0) 68%)",
        }}
      />

      {/* Warm Lantern Focal Halo */}
      <div
        style={{
          position: "absolute",
          left: "11%",
          top: "40%",
          width: 240,
          height: 240,
          borderRadius: "50%",
          background:
            "radial-gradient(circle, rgba(255, 226, 118, 0.42) 0%, rgba(255, 184, 66, 0.14) 45%, rgba(255,184,66,0) 75%)",
        }}
      />

      {/* Crisp Underwater Emerald Vignette for dramatic icon edge separation */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "radial-gradient(circle at 52% 48%, rgba(0,0,0,0) 58%, rgba(6, 28, 34, 0.42) 100%)",
        }}
      />

      {/* Subtle Polished Specular Rim Highlight */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          boxShadow:
            "inset 0 10px 24px rgba(255, 248, 220, 0.34), inset 0 -18px 34px rgba(5, 24, 30, 0.55)",
        }}
      />
    </AbsoluteFill>
  );
};
