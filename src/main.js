import './style.css'
import liff from '@line/liff'

// Replace with your actual LIFF ID in a .env file (VITE_LIFF_ID=...)
const LIFF_ID = import.meta.env.VITE_LIFF_ID || 'YOUR_LIFF_ID_MANUAL_FALLBACK';


const initLiff = async () => {
  const statusElement = document.getElementById('liff-status');

  try {
    if (LIFF_ID === 'YOUR_LIFF_ID') {
      throw new Error('LIFF ID is not set.');
    }

    await liff.init({ liffId: LIFF_ID });

    if (liff.isLoggedIn()) {
      const profile = await liff.getProfile();
      statusElement.textContent = `Hello, ${profile.displayName}`;
    } else {
      statusElement.textContent = 'Guest User (Not logged in)';
      // Trigger login if needed: liff.login();
    }
  } catch (error) {
    console.warn('LIFF Initialization failed (Expected if LIFF ID is missing):', error);
    statusElement.textContent = `LIFF Mode: Offline / Preview (${error.message})`;
  }
};

// Initialize app
document.addEventListener('DOMContentLoaded', () => {
  initLiff();
});
