// ==========================================================
// API.JS — Configuración central de Firebase + Spring Boot
// ==========================================================

// Importaciones estáticas (más seguras y sin errores de CORS)
import { initializeApp } from "https://www.gstatic.com/firebasejs/10.12.0/firebase-app.js";
import { getAuth } from "https://www.gstatic.com/firebasejs/10.12.0/firebase-auth.js";
import { getFirestore, doc, getDoc, setDoc } from "https://www.gstatic.com/firebasejs/10.12.0/firebase-firestore.js";

const API_URL = 'http://localhost:8081';

const firebaseConfig = {
  apiKey: "AIzaSyBamv1nq9xvSShK7TuP3RrI84X_3gxaAZI",
  authDomain: "ecomove-b649f.firebaseapp.com",
  projectId: "ecomove-b649f",
  storageBucket: "ecomove-b649f.firebasestorage.app",
  messagingSenderId: "553797062410",
  appId: "1:553797062410:web:df0326a0b31fc8dfb9f4f3",
  measurementId: "G-HJTZDZWQ05"
};


const app = initializeApp(firebaseConfig);

// Exportamos las instancias para que login.js, admin.js, etc. las usen
export const auth = getAuth(app);
export const db = getFirestore(app);

// Helper: Obtener el token del usuario actual
export async function obtenerToken() {
    if (!auth.currentUser) throw new Error('No hay usuario autenticado');
    return await auth.currentUser.getIdToken();
}

// Helper: Fetch autenticado contra Spring Boot
export async function apiFetch(endpoint, opciones = {}) {
    const token = await obtenerToken();
    const respuesta = await fetch(`${API_URL}${endpoint}`, {
        ...opciones,
        headers: {
            'Authorization': `Bearer ${token}`,
            'Content-Type': 'application/json',
            ...(opciones.headers || {})
        }
    });
    if (!respuesta.ok) {
        const err = await respuesta.json().catch(() => ({}));
        throw new Error(err.error || `Error HTTP: ${respuesta.status}`);
    }
    return respuesta;
}

// Helper: Asegurar perfil en Firestore (crea el documento si no existe)
export async function asegurarPerfil() {
    if (!auth.currentUser) throw new Error('Sin usuario');

    const uid = auth.currentUser.uid;
    const email = auth.currentUser.email;
    const ref = doc(db, 'usuarios', uid);
    
    // Intentar leer
    let snap = await getDoc(ref);

    if (!snap.exists()) {
        // Si no existe, crear perfil por defecto
        const nuevoPerfil = {
            nombre: email.split('@')[0],
            email: email,
            telefono: '',
            identificacion: '',
            direccion: '',
            rol: 'cliente',
            fecha_registro: new Date().toISOString()
        };
        await setDoc(ref, nuevoPerfil);
        return { id: uid, ...nuevoPerfil };
    }

    return { id: uid, ...snap.data() };
}