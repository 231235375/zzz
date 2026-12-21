'use client';

import type { LangCode } from './locales-config';

import { createInstance } from 'i18next';
import { useRef, useEffect } from 'react';
import { initReactI18next, I18nextProvider as Provider } from 'react-i18next';

import axios, { endpoints } from 'src/lib/axios';

import koCommon from './langs/ko/common.json';
import koNavbar from './langs/ko/navbar.json';
import jaCommon from './langs/ja/common.json';
import jaNavbar from './langs/ja/navbar.json';
import esCommon from './langs/es/common.json';
import esNavbar from './langs/es/navbar.json';
import enCommon from './langs/en/common.json';
import enNavbar from './langs/en/navbar.json';
import deCommon from './langs/de/common.json';
import deNavbar from './langs/de/navbar.json';
import cnCommon from './langs/cn/common.json';
import cnNavbar from './langs/cn/navbar.json';
import koLanding from './langs/ko/landing.json';
import jaLanding from './langs/ja/landing.json';
import esLanding from './langs/es/landing.json';
import enLanding from './langs/en/landing.json';
import deLanding from './langs/de/landing.json';
import cnLanding from './langs/cn/landing.json';
import koMessages from './langs/ko/messages.json';
import jaMessages from './langs/ja/messages.json';
import esMessages from './langs/es/messages.json';
import enMessages from './langs/en/messages.json';
import deMessages from './langs/de/messages.json';
import cnMessages from './langs/cn/messages.json';
import { i18nOptions, fallbackLng } from './locales-config';


// ----------------------------------------------------------------------

/**
 * Initialize i18next
 */
const I18N_NAMESPACES = ['common', 'messages', 'landing', 'admin', 'auth', 'navbar'];
const DATABASE_NAMESPACES = ['common', 'messages', 'landing', 'navbar'];

const I18N_RESOURCES = {
  cn: { common: cnCommon, messages: cnMessages, landing: cnLanding, navbar: cnNavbar },
  en: { common: enCommon, messages: enMessages, landing: enLanding, navbar: enNavbar },
  ko: { common: koCommon, messages: koMessages, landing: koLanding, navbar: koNavbar },
  ja: { common: jaCommon, messages: jaMessages, landing: jaLanding, navbar: jaNavbar },
  de: { common: deCommon, messages: deMessages, landing: deLanding, navbar: deNavbar },
  es: { common: esCommon, messages: esMessages, landing: esLanding, navbar: esNavbar },
};

function createI18n(lang: LangCode) {
  const instance = createInstance();

  instance.use(initReactI18next).init({
    ...i18nOptions(lang),
    ns: I18N_NAMESPACES,
    resources: I18N_RESOURCES,
    initAsync: false,
  });

  return instance;
}

// ----------------------------------------------------------------------

type I18nProviderProps = {
  lang?: LangCode;
  children: React.ReactNode;
};

export function I18nProvider({ lang, children }: I18nProviderProps) {
  const mounted = useRef(false);
  const initialLang = lang ?? fallbackLng;
  const i18nRef = useRef<ReturnType<typeof createI18n> | null>(null);

  if (!i18nRef.current) {
    i18nRef.current = createI18n(initialLang);
  }

  const i18n = i18nRef.current;

  if (!mounted.current && i18n.language !== initialLang) {
    i18n.changeLanguage(initialLang);
  }

  useEffect(() => {
    let active = true;
    const activeLang = lang ?? fallbackLng;
    void Promise.all(DATABASE_NAMESPACES.map(async (namespace) => {
      const response = await axios.get(endpoints.i18n.resources, { params: { lang: activeLang, namespace } });
      return response.data?.data ?? response.data;
    })).then((resources) => {
      if (!active) return;
      resources.forEach((resource) => {
        if (resource?.namespace && resource?.resources) {
          i18n.addResourceBundle(activeLang, resource.namespace, resource.resources, true, true);
        }
      });
    }).catch((error) => {
      // Keep the bundled locale as a safe fallback when the translation API is unavailable.
      console.error('Failed to load database translations', error);
    });
    return () => { active = false; };
  }, [i18n, lang]);

  useEffect(() => {
    mounted.current = true;
    const nextLang = lang ?? fallbackLng;

    if (i18n.language !== nextLang) {
      i18n.changeLanguage(nextLang);
    }
  }, [i18n, lang]);

  return <Provider i18n={i18n}>{children}</Provider>;
}
