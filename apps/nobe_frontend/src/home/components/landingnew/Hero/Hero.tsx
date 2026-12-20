'use client';

import type { RefObject, CSSProperties } from 'react';
import type { PublicSiteInfo } from 'src/types/system-setting';
import type { ThemeColorPreset } from 'src/theme/with-settings';

import { FaArrowRight } from 'react-icons/fa6';
import { useRef, useState, useEffect, useCallback } from 'react';

import { paths } from 'src/routes/paths';

import { Link } from 'src/home/router';
import { useTranslate } from 'src/locales';
import { primaryColorPresets } from 'src/theme/with-settings';

import { useSettingsContext } from 'src/components/settings';

import { useAuthContext } from 'src/auth/hooks';

import { getHeroCodeSnippets, type HeroCodeSnippet } from './hero-content';

const DEFAULT_API_BASE_URL = '/v1';
const THEME_ATTRIBUTE = 'data-color-scheme';

type HeroPalette = {
  readonly accentColor: string;
  readonly accentForeground: string;
  readonly dotGradientFrom: string;
  readonly dotGradientTo: string;
};

type HeroCodeDropdownProps = {
  readonly activeSnippet: number;
  readonly dropdownOpen: boolean;
  readonly dropdownRef: RefObject<HTMLDivElement | null>;
  readonly onSelect: (index: number) => void;
  readonly onToggle: () => void;
  readonly snippetLabel: string;
  readonly snippets: readonly HeroCodeSnippet[];
};

function getActiveSnippet(snippets: readonly HeroCodeSnippet[], snippetIndex: number) {
  const snippet = snippets[snippetIndex];

  if (!snippet) {
    throw new Error(`Missing hero code snippet for index ${snippetIndex}`);
  }

  return snippet;
}

function getBrowserApiBaseUrl(): string {
  return `${window.location.protocol}//${window.location.host}/v1`;
}

function useApiBaseUrl(): string {
  const [apiBaseUrl, setApiBaseUrl] = useState(DEFAULT_API_BASE_URL);

  useEffect(() => {
    setApiBaseUrl(getBrowserApiBaseUrl());
  }, []);

  return apiBaseUrl;
}

function hexToRgba(hex: string, alpha: number): string {
  const cleanHex = hex.replace('#', '').trim();
  let r = 0;
  let g = 0;
  let b = 0;

  if (cleanHex.length === 3) {
    r = parseInt(cleanHex[0] + cleanHex[0], 16);
    g = parseInt(cleanHex[1] + cleanHex[1], 16);
    b = parseInt(cleanHex[2] + cleanHex[2], 16);
  } else if (cleanHex.length === 6) {
    r = parseInt(cleanHex.slice(0, 2), 16);
    g = parseInt(cleanHex.slice(2, 4), 16);
    b = parseInt(cleanHex.slice(4, 6), 16);
  }

  return `rgba(${r}, ${g}, ${b}, ${alpha})`;
}

function getHeroPalette(primaryColor: ThemeColorPreset, isDark: boolean): HeroPalette {
  const preset = primaryColorPresets[primaryColor] || primaryColorPresets.default;

  return {
    accentColor: preset.main,
    accentForeground: preset.contrastText,
    dotGradientFrom: hexToRgba(preset.main, isDark ? 0.3 : 0.35),
    dotGradientTo: hexToRgba(isDark ? (preset.light || preset.main) : (preset.dark || preset.main), 0.24),
  };
}

function useHeroPalette(): HeroPalette {
  const { state } = useSettingsContext();
  const [isDark, setIsDark] = useState(false);

  useEffect(() => {
    const checkDark = () => {
      setIsDark(document.documentElement.getAttribute(THEME_ATTRIBUTE) === 'dark');
    };

    checkDark();

    const observer = new MutationObserver(checkDark);
    observer.observe(document.documentElement, { attributeFilter: [THEME_ATTRIBUTE] });

    return () => observer.disconnect();
  }, []);

  return getHeroPalette(state.primaryColor, isDark);
}

function HeroCodeDropdown(props: HeroCodeDropdownProps) {
  const { activeSnippet, dropdownOpen, dropdownRef, onSelect, onToggle, snippetLabel, snippets } = props;

  return (
    <div className="ln-hero-code-dropdown" ref={dropdownRef}>
      <button className="ln-hero-code-dropdown-trigger" onClick={onToggle}>
        {snippetLabel}
        <svg
          className={`ln-hero-code-caret${dropdownOpen ? ' open' : ''}`}
          width="8"
          height="5"
          viewBox="0 0 8 5"
          fill="none"
        >
          <path d="M1 1L4 4L7 1" stroke="currentColor" strokeLinecap="round" strokeLinejoin="round" strokeWidth="1.5" />
        </svg>
      </button>

      <div className={`ln-hero-code-dropdown-menu${dropdownOpen ? ' open' : ''}`}>
        {snippets.map((item, index) => (
          <button
            key={item.label}
            className={`ln-hero-code-dropdown-item${index === activeSnippet ? ' active' : ''}`}
            onClick={() => onSelect(index)}
          >
            {item.label}
          </button>
        ))}
      </div>
    </div>
  );
}

function HeroCodeWindow({ siteName }: { readonly siteName: string }) {
  const { t } = useTranslate('landing');
  const [activeSnippet, setActiveSnippet] = useState(0);
  const [dropdownOpen, setDropdownOpen] = useState(false);
  const dropdownRef = useRef<HTMLDivElement | null>(null);
  const apiBaseUrl = useApiBaseUrl();
  const snippets = getHeroCodeSnippets(t, siteName);
  const snippet = getActiveSnippet(snippets, activeSnippet);

  const toggleDropdown = useCallback(() => setDropdownOpen((prev) => !prev), []);
  const selectSnippet = useCallback((index: number) => {
    setActiveSnippet(index);
    setDropdownOpen(false);
  }, []);

  useEffect(() => {
    const onClickOutside = (event: PointerEvent) => {
      if (event.target instanceof Node && dropdownRef.current?.contains(event.target)) {
        return;
      }

      setDropdownOpen(false);
    };

    document.addEventListener('pointerdown', onClickOutside);

    return () => document.removeEventListener('pointerdown', onClickOutside);
  }, []);

  return (
    <div className="ln-hero-code-window">
      <div className="ln-hero-code-titlebar">
        <div className="ln-hero-code-dots">
          <span />
          <span />
          <span />
        </div>

        <div className="ln-hero-code-titlebar-actions">
          <HeroCodeDropdown
            activeSnippet={activeSnippet}
            dropdownOpen={dropdownOpen}
            dropdownRef={dropdownRef}
            onSelect={selectSnippet}
            onToggle={toggleDropdown}
            snippetLabel={snippet.label}
            snippets={snippets}
          />
        </div>
      </div>

      <div className="ln-hero-code-body">
        <pre className="ln-hero-code-pre">
          <code>{snippet.code(apiBaseUrl)}</code>
        </pre>
      </div>

      <p className="ln-hero-code-hint">
        {t('hero.code.baseUrl')}: {apiBaseUrl}
      </p>
    </div>
  );
}

function HeroCopy({ palette, siteInfo }: { readonly palette: HeroPalette; readonly siteInfo: PublicSiteInfo }) {
  const { t } = useTranslate('landing');
  const { authenticated } = useAuthContext();

  return (
    <div className="ln-hero-left">
      <Link to={paths.dashboard.modelStatus} className="ln-hero-tag">
        <span
          className="ln-hero-tag-new"
          style={{ background: palette.accentColor, color: palette.accentForeground }}
        >
          {t('hero.badge')}
        </span>
        {t('hero.badgeSuffix')} <FaArrowRight size={10} />
      </Link>

      <h1 className="ln-hero-headline">
        <span className="ln-hero-headline-line">{siteInfo.site_name}</span>
        <br />
        <span className="ln-hero-headline-line">{t('hero.headlineSuffix')}</span>
      </h1>

      <p className="ln-hero-description">{siteInfo.site_subtitle}</p>

      <div className="ln-hero-buttons">
        {authenticated ? (
          <>
            <Link
              to={paths.dashboard.root}
              className="ln-hero-btn ln-hero-btn-primary"
              style={{
                background: palette.accentColor,
                borderColor: palette.accentColor,
                color: palette.accentForeground,
              }}
            >
              {t('hero.buttons.console')}
            </Link>
            <Link to={paths.dashboard.models} className="ln-hero-btn ln-hero-btn-secondary">
              {t('hero.buttons.catalog')}
            </Link>
          </>
        ) : (
          <>
            <Link
              to={paths.auth.jwt.signIn}
              className="ln-hero-btn ln-hero-btn-primary"
              style={{
                background: palette.accentColor,
                borderColor: palette.accentColor,
                color: palette.accentForeground,
              }}
            >
              {t('hero.buttons.signIn')}
            </Link>
            <Link to={paths.auth.jwt.signUp} className="ln-hero-btn ln-hero-btn-secondary">
              {t('hero.buttons.signUp')}
            </Link>
          </>
        )}
      </div>
    </div>
  );
}

type HeroProps = {
  readonly siteInfo: PublicSiteInfo;
  readonly visualReady: boolean;
};

export default function Hero({ siteInfo, visualReady }: HeroProps) {
  const palette = useHeroPalette();
  return (
    <section className="ln-hero">
      <div className="ln-hero-content">
        <HeroCopy palette={palette} siteInfo={siteInfo} />
        <div className="ln-hero-right">
          <HeroCodeWindow siteName={siteInfo.site_name} />
        </div>
      </div>
    </section>
  );
}
