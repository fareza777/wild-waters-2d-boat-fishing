import React from "react";
import { Composition, Still } from "remotion";
import { AppIcon1024 } from "./compositions/AppIcon";
import { FeatureBanner } from "./compositions/FeatureBanner";
import { PLAYSTORE_SPECS, PlayStoreScreenshot } from "./compositions/PlayStoreScreenshots";
import { PromoPortrait } from "./compositions/PromoPortrait";
import { PromoLandscape } from "./compositions/PromoLandscape";

export const RemotionRoot: React.FC = () => {
  return (
    <>
      {/* 1. Play Store App Icon Master (1024x1024 -> also downscaled to 512x512 RGB) */}
      <Still id="AppIcon1024" component={AppIcon1024} width={1024} height={1024} />

      {/* 2. Google Play Feature Graphic Banner (1024x500) */}
      <Still id="FeatureBanner" component={FeatureBanner} width={1024} height={500} />

      {/* 3. 8 Full-Hook Premium Google Play Store Screenshots (1080x1920 Portrait) */}
      {PLAYSTORE_SPECS.map((spec) => (
        <Still
          key={spec.id}
          id={spec.id}
          component={() => <PlayStoreScreenshot spec={spec} />}
          width={1080}
          height={1920}
        />
      ))}

      {/* 4. Portrait Promo Video (1080x1920, 30fps, 30s) */}
      <Composition
        id="PromoPortrait"
        component={PromoPortrait}
        durationInFrames={900}
        fps={30}
        width={1080}
        height={1920}
      />

      {/* 5. Landscape Promo Video (1920x1080, 30fps, 30s) */}
      <Composition
        id="PromoLandscape"
        component={PromoLandscape}
        durationInFrames={900}
        fps={30}
        width={1920}
        height={1080}
      />
    </>
  );
};
