const { test, expect } = require('@playwright/test');

const { E2E_EMAIL, E2E_PASSWORD } = process.env;

const MENU = [
  { link: 'Mapa', path: '/' },
  { link: 'Lista', path: '/publications' },
  { link: 'Nueva', path: '/publications/new' },
  { link: 'Nosotros', path: '/about_us' },
  { link: 'Administración', path: '/users/sign_in' },
];

// Says nothing about where images are hosted, so it holds for any image store.
async function expectImagesToLoad(page) {
  const images = page.locator('img:not(#map img)');
  expect(await images.count(), `images on ${page.url()}`).toBeGreaterThan(0);
  for (const image of await images.all()) {
    const src = await image.getAttribute('src');
    await expect
      .poll(() => image.evaluate((img) => img.complete && img.naturalWidth), {
        message: `image ${src} on ${page.url()}`,
      })
      .toBeGreaterThan(0);
  }
}

function publicationRow(page, name) {
  return page.getByRole('row').filter({ hasText: name });
}

test('every menu page opens with its styles and scripts', async ({ page, baseURL }) => {
  const failures = [];
  page.on('response', (response) => {
    const sameOrigin = new URL(response.url()).origin === new URL(baseURL).origin;
    if (sameOrigin && response.status() >= 400 && !response.url().endsWith('/favicon.ico')) {
      failures.push(`${response.status()} ${response.url()}`);
    }
  });

  await page.goto('/');
  for (const { link, path } of MENU) {
    await page.locator('nav').getByRole('link', { name: link, exact: true }).click();
    await expect(page).toHaveURL(new URL(path, baseURL).href);
    await expect(page.locator('nav')).toBeVisible();
  }

  // The compiled CSS and JavaScript arrived and ran.
  await expect(page.locator('nav')).not.toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
  expect(await page.evaluate(() => typeof window.jQuery)).toBe('function');
  expect(failures).toEqual([]);
});

test('the map draws and has publications on it', async ({ page }) => {
  await page.goto('/');
  await expect(page.locator('#map .gm-style').first()).toBeVisible({ timeout: 30_000 });
  // Google shows this box when it rejects the API key, for example on a new domain.
  await expect(page.locator('.gm-err-container')).toHaveCount(0);
  expect(await page.locator('#map script').first().textContent()).toContain('/publications/');
});

test('a publication opens from the list, with its images', async ({ page }) => {
  await page.goto('/publications');
  const row = page.locator('tbody tr').first();
  const name = (await row.locator('b').innerText()).trim();
  await row.getByRole('link').click();

  await expect(page.getByRole('heading', { level: 1 })).toContainText(name);
  await expectImagesToLoad(page);
});

test('tag icons load', async ({ page }) => {
  await page.goto('/tags');
  await expect(page.locator('table img').first()).toBeAttached();
  await expectImagesToLoad(page);
});

test('map marker icons load', async ({ page }) => {
  await page.goto('/');
  const script = await page.locator('#map script').first().textContent();
  const urls = [...script.matchAll(/normal: ("https?:[^"]+")/g)].map((match) => JSON.parse(match[1]));
  expect(urls.length).toBeGreaterThan(0);
  for (const url of urls) {
    const response = await page.request.get(url);
    expect(response.status(), url).toBe(200);
    expect(response.headers()['content-type'], url).toMatch(/^image\//);
  }
});

test('review page is closed to visitors', async ({ page, baseURL }) => {
  await page.goto('/publications/review');
  await expect(page).toHaveURL(new URL('/users/sign_in', baseURL).href);
});

// The only test that writes. It runs only when given an admin account.
test('a submitted publication is reviewed, published and deleted', async ({ page, browser }) => {
  test.skip(!E2E_EMAIL || !E2E_PASSWORD, 'set E2E_EMAIL and E2E_PASSWORD to run this test');

  const name = `E2E smoke ${Date.now()}`;
  const visitorContext = await browser.newContext();
  const visitor = await visitorContext.newPage();
  page.on('dialog', (dialog) => dialog.accept());

  // The sign-in page only offers Facebook, but the app also accepts a password.
  await page.goto('/users/sign_in');
  const token = await page.locator('meta[name="csrf-token"]').getAttribute('content');
  await page.request.post('/users/sign_in', {
    form: {
      authenticity_token: token,
      'user[email]': E2E_EMAIL,
      'user[password]': E2E_PASSWORD,
    },
  });
  await page.goto('/publications/review');
  await expect(page.getByRole('heading', { name: 'Revision de publicaciones' })).toBeVisible();

  try {
    await visitor.goto('/publications/new');
    await visitor.locator('#publication_name').fill(name);
    await visitor.locator('#publication_description').fill('Created by the smoke tests');
    await visitor.locator('#publication_country').fill('Argentina');
    await visitor.locator('#publication_province').fill('Buenos Aires');
    await visitor.locator('#publication_locality').fill('La Plata');
    await visitor.locator('#publication_address').fill('Calle 7');
    await visitor.locator('form.new_publication [type="submit"]').click();
    await expect(visitor.locator('table')).toBeVisible();
    await expect(publicationRow(visitor, name)).toHaveCount(0);

    await page.reload();
    await publicationRow(page, name).locator('a[href$="/approve"]').click();
    await expect(publicationRow(page, name).locator('a[href$="/revoke"]')).toBeVisible();

    await visitor.reload();
    await expect(publicationRow(visitor, name)).toHaveCount(1);
  } finally {
    // Also cleans up when a step above failed.
    await page.goto('/publications/review');
    if (await publicationRow(page, name).count()) {
      await publicationRow(page, name).locator('a[data-method="delete"]').click();
      await expect(publicationRow(page, name)).toHaveCount(0);
    }
    await visitorContext.close();
  }
});
