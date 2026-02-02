/**
 * Zubora Meshi Agent - Google Form Redirector
 * Redirects user to Google Form with LINE User ID pre-filled
 */

// Configuration - USER MUST UPDATE THESE
const CONFIG = {
    LIFF_ID: '2008924886-fYDoYwtW',
    // Replace with your Google Form URL (viewform link)
    GOOGLE_FORM_URL: 'https://docs.google.com/forms/d/e/1FAIpQLSdv6RReju4n05WnxFFMBUDJLLGd7tdU5qAIwvkZFKF5sdIuHQ/viewform',
    // Replace with the "Entry ID" for the LINE User ID field (inspect element on Google Form to find entry.xxxxxx)
    USER_ID_ENTRY_FIELD: 'entry.1664259870'
};

async function initializeLiff() {
    const statusMsg = document.getElementById('status-message');
    const manualLink = document.getElementById('manual-link');

    try {
        await liff.init({ liffId: CONFIG.LIFF_ID });

        if (!liff.isLoggedIn()) {
            liff.login();
            return;
        }

        const profile = await liff.getProfile();
        const userId = profile.userId;

        // Construct URL
        const formUrl = new URL(CONFIG.GOOGLE_FORM_URL);
        formUrl.searchParams.append(CONFIG.USER_ID_ENTRY_FIELD, userId);

        // Optional: Pre-fill display name if you have a field for it
        // formUrl.searchParams.append('entry.YOUR_NAME_FIELD_ID', profile.displayName);

        const finalUrl = formUrl.toString();

        statusMsg.textContent = "フォームへ移動します...";

        // Show manual link just in case
        manualLink.href = finalUrl;
        manualLink.style.display = 'inline';

        // Redirect
        setTimeout(() => {
            window.location.replace(finalUrl);
        }, 800);

    } catch (error) {
        console.error('LIFF Error:', error);
        statusMsg.textContent = "エラーが発生しました。LIFF設定を確認してください。";
        // Fallback for testing/dev
        if (CONFIG.LIFF_ID === 'YOUR_LIFF_ID') {
            statusMsg.innerHTML = "LIFF IDが設定されていません。<br>src/liff/zubora/app.js を編集してください。";
        }
    }
}

document.addEventListener('DOMContentLoaded', initializeLiff);
