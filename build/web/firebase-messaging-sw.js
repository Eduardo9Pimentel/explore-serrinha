importScripts("https://www.gstatic.com/firebasejs/8.10.0/firebase-app.js");
importScripts("https://www.gstatic.com/firebasejs/8.10.0/firebase-messaging.js");

// COPIE OS DADOS DA TELA DO FIREBASE AQUI (Do passo anterior)
firebase.initializeApp({
  apiKey: "AIzaSyDkljZL-IdUkAef2cMLMKbePdLvIC-9hCI",
  authDomain: "explore-serrinha.firebaseapp.com",
  projectId: "explore-serrinha",
  storageBucket: "explore-serrinha.firebasestorage.app",
  messagingSenderId: "805646315269",
  appId: "1:805646315269:web:a73a28a9303675c831916c"
});

const messaging = firebase.messaging();

// Isso permite receber avisos em background
messaging.onBackgroundMessage(function(payload) {
  console.log('[firebase-messaging-sw.js] Notificação recebida:', payload);
  // O navegador exibe a notificação automaticamente se tiver título e corpo
});