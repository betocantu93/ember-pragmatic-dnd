'use strict';

// TEST_OUT: build/run from another directory (lets two test runs share a checkout).
const outDir = process.env.TEST_OUT || 'dist-tests';

if (typeof module !== 'undefined') {
  module.exports = {
    test_page: 'tests/index.html?hidepassed',
    cwd: outDir,
    disable_watching: true,
    launch_in_ci: ['Chrome'],
    launch_in_dev: ['Chrome'],
    browser_start_timeout: 120,
    // e.g. CHROME_BIN=/opt/pw-browsers/chromium-1243/chrome-linux64/chrome on machines without Chrome on PATH
    ...(process.env.CHROME_BIN
      ? { browser_paths: { Chrome: process.env.CHROME_BIN } }
      : {}),
    browser_args: {
      Chrome: {
        ci: [
          // --no-sandbox is needed when running Chrome inside a container
          process.env.CI ? '--no-sandbox' : null,
          '--headless=new',
          '--disable-dev-shm-usage',
          '--disable-software-rasterizer',
          '--mute-audio',
          '--remote-debugging-port=0',
          '--window-size=1440,900',
        ].filter(Boolean),
      },
    },
  };
}
