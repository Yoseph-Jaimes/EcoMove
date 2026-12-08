import { auth } from './api.js';
import { signInWithEmailAndPassword } from 'https://www.gstatic.com/firebasejs/10.12.0/firebase-auth.js';

document.getElementById('loginForm').addEventListener('submit', async (e) => {
    e.preventDefault();

    const email = document.getElementById('email').value;
    const password = document.getElementById('password').value;
    const mensajeDiv = document.getElementById('mensaje');

    mensajeDiv.style.color = 'blue';
    mensajeDiv.innerText = 'Conectando...';

    try {
        const cred = await signInWithEmailAndPassword(auth, email, password);
        const token = await cred.user.getIdToken();

        const res = await fetch('http://localhost:8081/api/usuarios/perfil', {
            headers: { 'Authorization': `Bearer ${token}` }
        });

        if (!res.ok) throw new Error('No se pudo obtener el perfil.');
        const perfil = await res.json();
        const rol = (perfil.rol || 'cliente').toUpperCase();

        localStorage.setItem('usuarioLogueado', JSON.stringify({
            uid: cred.user.uid,
            email: cred.user.email,
            nombre: perfil.nombre || email,
            rol: rol,
            token: token
        }));

        mensajeDiv.style.color = 'green';
        mensajeDiv.innerText = `¡Bienvenido, ${perfil.nombre || email}!`;

        setTimeout(() => {
            if (rol === 'ADMIN') window.location.href = 'admin.html';
            else if (rol === 'EMPRESA') window.location.href = 'home_empresa.html';
            else window.location.href = 'home_cliente.html';
        }, 1000);

    } catch (error) {
        console.error(error);
        mensajeDiv.style.color = 'red';
        mensajeDiv.innerText = 'Credenciales incorrectas o error de conexión';
    }
});