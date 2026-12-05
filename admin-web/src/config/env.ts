export const ENV = {
  API_BASE_URL: import.meta.env.VITE_API_BASE_URL || 'http://localhost:8090/api/v1/admin',
  USE_MOCK_API: import.meta.env.VITE_USE_MOCK_API !== 'false',
  USE_LIVE_ADMIN_API: import.meta.env.VITE_USE_LIVE_ADMIN_API !== 'false',
  APP_NAME: 'SAHAYAK Admin Portal',
  BRAND_TAGLINE: 'Every Skill. Every Service. One Platform.',
};
