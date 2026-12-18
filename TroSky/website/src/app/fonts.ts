import localFont from "next/font/local";

/* Inter, self-hosted through next/font from the @fontsource-variable/inter
   files, as one family in two unicode ranges (the same split Fontsource uses):
   - latin: preloaded, so text is laid out once in Inter instead of in a
     fallback font and then again when Inter arrives;
   - latin-ext: loaded only on pages that use it. It holds the cedi sign
     (U+20B5) in "GH₵", and Ghanaian letters such as ɛ and ɔ.

   next/font names the family after the exported constant and puts that name
   in --font-inter ("inter", "inter Fallback"). Both @font-face rules are given
   that name, so the one family covers both ranges. next/font only accepts
   literal options, so the name is written out twice. */

export const inter = localFont({
  src: "../../node_modules/@fontsource-variable/inter/files/inter-latin-wght-normal.woff2",
  weight: "100 900",
  display: "swap",
  preload: true,
  adjustFontFallback: "Arial",
  variable: "--font-inter",
  declarations: [
    { prop: "font-family", value: "inter" },
    {
      prop: "unicode-range",
      value:
        "U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02C6,U+02DA,U+02DC,U+0304,U+0308,U+0329,U+2000-206F,U+20AC,U+2122,U+2191,U+2193,U+2212,U+2215,U+FEFF,U+FFFD",
    },
  ],
});

export const interLatinExt = localFont({
  src: "../../node_modules/@fontsource-variable/inter/files/inter-latin-ext-wght-normal.woff2",
  weight: "100 900",
  display: "swap",
  preload: false,
  adjustFontFallback: false,
  // Not used by the CSS; putting its class on <html> brings in this @font-face.
  variable: "--font-inter-ext",
  declarations: [
    { prop: "font-family", value: "inter" },
    {
      prop: "unicode-range",
      value:
        "U+0100-02BA,U+02BD-02C5,U+02C7-02CC,U+02CE-02D7,U+02DD-02FF,U+0304,U+0308,U+0329,U+1D00-1DBF,U+1E00-1E9F,U+1EF2-1EFF,U+2020,U+20A0-20AB,U+20AD-20C0,U+2113,U+2C60-2C7F,U+A720-A7FF",
    },
  ],
});

/* Plus Jakarta Sans, the TroSky app's heading font (trosky_ui uses it for
   titles and large figures), set up the same way as Inter. Its variable
   weights run from 200 to 800. Where a heading uses a character the font
   lacks, the browser falls back to Inter (see --font-heading). */

export const jakarta = localFont({
  src: "../../node_modules/@fontsource-variable/plus-jakarta-sans/files/plus-jakarta-sans-latin-wght-normal.woff2",
  weight: "200 800",
  display: "swap",
  preload: true,
  adjustFontFallback: "Arial",
  variable: "--font-jakarta",
  declarations: [
    { prop: "font-family", value: "jakarta" },
    {
      prop: "unicode-range",
      value:
        "U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02C6,U+02DA,U+02DC,U+0304,U+0308,U+0329,U+2000-206F,U+20AC,U+2122,U+2191,U+2193,U+2212,U+2215,U+FEFF,U+FFFD",
    },
  ],
});

export const jakartaLatinExt = localFont({
  src: "../../node_modules/@fontsource-variable/plus-jakarta-sans/files/plus-jakarta-sans-latin-ext-wght-normal.woff2",
  weight: "200 800",
  display: "swap",
  preload: false,
  adjustFontFallback: false,
  variable: "--font-jakarta-ext",
  declarations: [
    { prop: "font-family", value: "jakarta" },
    {
      prop: "unicode-range",
      value:
        "U+0100-02BA,U+02BD-02C5,U+02C7-02CC,U+02CE-02D7,U+02DD-02FF,U+0304,U+0308,U+0329,U+1D00-1DBF,U+1E00-1E9F,U+1EF2-1EFF,U+2020,U+20A0-20AB,U+20AD-20C0,U+2113,U+2C60-2C7F,U+A720-A7FF",
    },
  ],
});
