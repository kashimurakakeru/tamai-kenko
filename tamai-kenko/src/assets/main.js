(() => {
  const $ = (s, el = document) => el.querySelector(s);
  const $$ = (s, el = document) => [...el.querySelectorAll(s)];
  const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;

  // Loader: home only, once per session
  const loader = $('.loader');
  if (loader) {
    if (sessionStorage.getItem('seen')) loader.remove();
    else {
      sessionStorage.setItem('seen', '1');
      document.body.style.overflow = 'hidden';
      setTimeout(() => { loader.classList.add('done'); document.body.style.overflow = ''; setTimeout(() => loader.remove(), 1200); }, reduce ? 0 : 1300);
    }
  }

  // Line drawing: measure each path so the dash animation fits exactly
  $$('.draw').forEach(p => { try { p.style.setProperty('--len', Math.ceil(p.getTotalLength()) + 2); } catch (e) {} });

  // Header: solid after scroll, hides when scrolling down
  const header = $('.site-header');
  const floatCta = $('.float-cta');
  const footer = $('.site-footer');
  const bar = $('.progress');
  const art = $('.a-body');
  let lastY = scrollY;
  const onScroll = () => {
    const y = scrollY;
    header.classList.toggle('scrolled', y > 10);
    header.classList.toggle('hide', y > 400 && y > lastY && !document.body.classList.contains('menu-open'));
    lastY = y;
    if (floatCta && footer) floatCta.classList.toggle('hide', footer.getBoundingClientRect().top < innerHeight - 40);
    if (bar && art) {
      const r = art.getBoundingClientRect();
      bar.style.transform = `scaleX(${Math.min(1, Math.max(0, (innerHeight * 0.4 - r.top) / r.height))})`;
    }
  };
  addEventListener('scroll', onScroll, { passive: true });
  onScroll();

  // Mobile menu
  const toggle = $('.menu-toggle'), nav = $('.nav');
  if (toggle && nav) {
    const set = open => {
      nav.classList.toggle('open', open); toggle.classList.toggle('open', open);
      toggle.setAttribute('aria-expanded', String(open));
      document.body.classList.toggle('menu-open', open);
      document.body.style.overflow = open ? 'hidden' : '';
    };
    toggle.addEventListener('click', () => set(!nav.classList.contains('open')));
    $$('a', nav).forEach(a => a.addEventListener('click', () => set(false)));
  }

  // Reveal on scroll, staggered inside [data-stagger] groups
  $$('[data-stagger]').forEach(g => $$('.reveal', g).forEach((el, i) => el.style.setProperty('--rd', Math.min(i * 0.06, 0.24) + 's')));
  // Start the fade a little before an element enters the screen, and never leave
  // anything above the fold hidden (fast flick scrolls on phones can skip past it).
  const io = new IntersectionObserver(es => es.forEach(e => {
    if (e.isIntersecting) { e.target.classList.add('in'); io.unobserve(e.target); }
  }), { threshold: 0, rootMargin: '0px 0px 12% 0px' });
  const pending = $$('.reveal');
  pending.forEach(el => io.observe(el));
  const sweep = () => { const lim = innerHeight * 1.05; pending.forEach(el => { if (!el.classList.contains('in') && el.getBoundingClientRect().top < lim) el.classList.add('in'); }); };
  addEventListener('scroll', () => requestAnimationFrame(sweep), { passive: true });
  sweep();

  // Counters
  const cio = new IntersectionObserver(es => es.forEach(e => {
    if (!e.isIntersecting) return;
    const el = e.target, to = +el.dataset.count, t0 = performance.now(), dur = reduce ? 1 : 1600;
    const tick = t => { const k = Math.min(1, (t - t0) / dur); el.textContent = Math.round(to * (1 - Math.pow(1 - k, 4))); if (k < 1) requestAnimationFrame(tick); };
    requestAnimationFrame(tick); cio.unobserve(el);
  }), { threshold: 0.6 });
  $$('[data-count]').forEach(el => cio.observe(el));

  // Build story: the drawing assembles as each step scrolls into view
  const story = $('.story');
  if (story) {
    const steps = $$('.st', story), layers = $$('.layer', story), count = $('.count b', story);
    const sio = new IntersectionObserver(es => es.forEach(e => {
      if (!e.isIntersecting) return;
      const n = steps.indexOf(e.target);
      steps.forEach((s, i) => s.classList.toggle('active', i === n));
      layers.forEach(l => l.classList.toggle('on', +l.dataset.step <= n));
      if (count) count.textContent = String(n + 1).padStart(2, '0');
    }), { rootMargin: matchMedia('(max-width:960px)').matches ? '-58% 0px -22% 0px' : '-45% 0px -45% 0px' });
    steps.forEach(s => sio.observe(s));
  }

  // Article TOC highlight
  const tocLinks = $$('.toc a');
  if (tocLinks.length) {
    const map = new Map(tocLinks.map(a => [a.getAttribute('href').slice(1), a]));
    const tio = new IntersectionObserver(es => es.forEach(e => {
      if (e.isIntersecting) { tocLinks.forEach(a => a.classList.remove('on')); map.get(e.target.id)?.classList.add('on'); }
    }), { rootMargin: '-20% 0px -70% 0px' });
    $$('.a-body h2[id]').forEach(h => tio.observe(h));
  }

  // Subtle magnetic pull on round buttons (pointer devices only)
  if (matchMedia('(hover:hover)').matches && !reduce) {
    $$('.dual .go,.svc .go,.btn-accent').forEach(b => {
      b.addEventListener('mousemove', ev => { const r = b.getBoundingClientRect(); b.style.translate = `${(ev.clientX - r.left - r.width / 2) * 0.15}px ${(ev.clientY - r.top - r.height / 2) * 0.25}px`; });
      b.addEventListener('mouseleave', () => { b.style.translate = ''; });
    });
  }

  // Forms: post to config.form_endpoint when set; otherwise point people to the phone
  $$('form[data-form]').forEach(form => {
    const msg = $('.form-msg', form);
    const show = (cls, text) => { msg.className = 'form-msg show ' + cls; msg.textContent = text; };
    form.addEventListener('submit', async ev => {
      ev.preventDefault();
      if (!form.reportValidity()) return;
      const { endpoint, phone } = form.dataset;
      if (!endpoint) { show('info', `ただいまフォームの準備中です。お手数ですがお電話（${phone}）でご連絡ください。`); return; }
      const btn = $('[type=submit]', form); btn.disabled = true;
      try {
        const res = await fetch(endpoint, { method: 'POST', body: new FormData(form), headers: { Accept: 'application/json' } });
        if (!res.ok) throw new Error(res.status);
        form.reset();
        show('ok', form.dataset.done || '送信しました。担当者より3営業日以内にご連絡いたします。');
        window.gtag?.('event', form.dataset.form === 'entry' ? 'recruit_entry' : 'contact', {});
      } catch (e) {
        show('info', `送信できませんでした。お手数ですがお電話（${phone}）でご連絡ください。`);
      } finally { btn.disabled = false; }
    });
  });

  const type = new URLSearchParams(location.search).get('type');
  if (type) { const r = $(`input[name="entry_type"][value="${type}"]`); if (r) r.checked = true; }
})();
