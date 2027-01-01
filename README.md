# Intro ![Testing](https://github.com/PabloScolpino/PublicationMapper/workflows/Testing/badge.svg) [![codecov](https://codecov.io/gh/PabloScolpino/publication-mapper/branch/master/graph/badge.svg?token=r49x8jksCM)](https://codecov.io/gh/PabloScolpino/publication-mapper)

# Live System

[Visit the app hosted on Heroku](https://publicationmapper.herokuapp.com/)


# Smoke tests

A few browser tests in `e2e/` check that the app works after a move or an upgrade. They need Node 18 or newer, not Ruby.

```sh
cd e2e
npm install
npx playwright install chromium

npm test                                                   # http://localhost:3000
BASE_URL=https://publicationmapper.herokuapp.com npm test  # any deployed URL
```

They expect at least one approved publication and one tag with an icon.

By default they change nothing. With `E2E_EMAIL` and `E2E_PASSWORD` set to a user that has a password, they also submit, approve and delete a publication. On a live site, visitors can see it for a few seconds.

GitHub Actions runs them on every pull request against a throwaway database, filled by `e2e/seed.rb`. To test a deployed URL, run the E2E workflow by hand from the Actions tab.
