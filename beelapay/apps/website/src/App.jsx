import React, { useEffect } from 'react';
import { Route, Routes, useLocation } from 'react-router-dom';
import '@fontsource-variable/noto-sans';
import './styles.css';
import { NOT_FOUND, pages } from './routes.jsx';
import { Header } from './components/Header.jsx';
import { Footer } from './components/Footer.jsx';

export function App() {
  const { pathname, hash } = useLocation();
  const path = pathname.replace(/(.)\/$/, '$1');

  useEffect(() => {
    document.title = (pages.find((p) => p.path === path) || NOT_FOUND).title;
    const target = hash && document.getElementById(hash.slice(1));
    if (target) target.scrollIntoView();
    else window.scrollTo(0, 0);
  }, [path, hash]);

  return (
    <>
      <a className="skip" href="#main">Skip to content</a>
      <Header key={path} />
      <main id="main">
        <Routes>
          {pages.map(({ path: p, Component }) => <Route key={p} path={p} element={<Component />} />)}
          <Route path="*" element={<NOT_FOUND.Component />} />
        </Routes>
      </main>
      <Footer />
    </>
  );
}
