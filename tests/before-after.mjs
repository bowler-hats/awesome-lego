// Screens compared before and after a pull request (shared workflow before-after.yml), all built by tests/before_after_pages.py.
// They come on top of the previews of scripts/previews.py, which stay the place to handle the pages and choose between versions.
// The names of the views are in French, like the page that shows them. The browser of the shared tool is French: the website
// sends it to its French pages, and the English ones are reached by the button of the language.
const english = async (page) => { await Promise.all([page.waitForURL((url) => !url.pathname.includes('/fr/')), page.click('#langbtn')]); await page.waitForLoadState('networkidle'); };
// What is folded is opened: it is seen, and its hidden places no longer vary from one reading to the next.
const unfold = (selector) => (page) => page.evaluate((s) => { for (const el of document.querySelectorAll(s)) el.open = true; }, selector);
const criteria = unfold('details.crit');
// The message of welcome goes away on its own: photographed at any other moment, it would look like a change. Gone, it waits
// just under the screen, in the middle of a whole page: it is put back in the flow, under everything else.
const welcomed = async (page) => {
  await page.waitForFunction(() => !document.querySelector('.toast.show'));
  await page.evaluate(() => { const toast = document.querySelector('.toast'); if (toast) Object.assign(toast.style, { position: 'static', transform: 'none', width: 'max-content', margin: '0 auto 24px' }); });
};
// The banner of a brand and its entries, all unfolded. The page draws its list in several goes: each look opens what has come
// since, until every card is there and holds its strengths, weaknesses and sources.
const brand = (page) => page.waitForFunction(() => {
  const folded = [...document.querySelectorAll('#list details')];
  for (const el of folded) el.open = true;
  return document.querySelector('#list .banner') && !document.querySelector('#list [data-ph]') && folded.every((e) => !e.dataset.d || e.dataset.f);
});
export default {
  title: 'Awesome LEGO',
  // media/site-preview*.png stay out: they show the version, taken again at each release for the README.
  paths: ['site-src', 'data/*.toml', 'media/fonts', 'media/icons', 'media/logos', 'media/logo.svg', 'media/social.png', 'scripts/build.py', 'scripts/previews.py', 'scripts/compare.html', 'scripts/social_image.py'],
  prepare: 'if [ -f tests/before_after_pages.py ]; then python3 tests/before_after_pages.py; else python3 scripts/build.py --site-only; fi', // a base older than that file
  root: 'site',
  time: '2026-12-29T00:00:00Z',
  // Not screens of their own: the pages declared below under another address, an entry or a filter of the directory (their
  // look: the view of a brand; their texts: the pages of texts), the copies of the website under a preview.
  ignore: /^(\.\.\/)*about\/|\/about\/#|#(entry|cat|crit)=|#(q|map)$|^$|^#|#top$|preview\/1\/(?!c\/$|compare\/$)/,
  views: [
    { name: 'Accueil', url: 'fr/' },
    { name: 'Accueil, en anglais', url: 'fr/?en', steps: english },
    { name: 'Carte dépliée', url: 'fr/?map', element: '#mapd', steps: unfold('#mapd') },
    { name: 'Annuaire en tableau', url: 'fr/#view=table' },
    { name: 'Marque et ses fiches dépliées', url: 'fr/#q=LEGO', steps: brand },
    { name: 'Points forts et faibles, toutes les fiches', url: 'preview/points.html' },
    { name: 'Textes de l’interface et sources des fiches', url: 'preview/texts.html' },
    { name: 'Observatoire', url: 'fr/#observatory' },
    { name: 'Observatoire, en anglais', url: 'fr/?en#observatory', steps: english },
    { name: 'À propos', url: 'fr/about/', steps: criteria },
    { name: 'À propos, en anglais', url: 'fr/about/?en', steps: async (page) => { await english(page); await criteria(page); } },
    { name: 'Coffre fermé', url: 'vault/' },
    { name: 'Coffre ouvert', url: 'vault/#open', steps: welcomed },
    { name: 'Page introuvable', url: '404.html' },
    { name: 'Image de partage', url: 'preview/social.html' },
    { name: 'Aperçus, liste', url: 'preview/' },
    { name: 'Aperçu, bandeau', url: 'preview/1/fr/about/', steps: criteria },
    { name: 'Aperçus, versions d’une demande', url: 'preview/1/c/' },
    { name: 'Aperçus, côte à côte', url: 'preview/1/compare/' },
  ],
};
