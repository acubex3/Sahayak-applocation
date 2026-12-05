/** @type {import('tailwindcss').Config} */
export default {
  content: ['./index.html', './src/**/*.{js,ts,jsx,tsx}'],
  theme: {
    extend: {
      colors: {
        sahayak: {
          green: '#0B4619',
          'green-hover': '#093814',
          'green-deep': '#063915',
          'green-light': '#DCFCE7',
          'green-soft': '#E6F4EA',
          canvas: '#F6F8F5',
          surface: '#FFFFFF',
          border: '#E5E8E3',
          muted: '#F3F5F2',
        },
      },
      fontFamily: {
        sans: ['Inter', 'system-ui', '-apple-system', 'BlinkMacSystemFont', 'Segoe UI', 'Roboto', 'sans-serif'],
      },
    },
  },
  plugins: [],
};
