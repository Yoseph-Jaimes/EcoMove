import { auth, db } from './api.js';
import { createUserWithEmailAndPassword } from 'https://www.gstatic.com/firebasejs/10.12.0/firebase-auth.js';
import { doc, setDoc } from 'https://www.gstatic.com/firebasejs/10.12.0/firebase-firestore.js';

window.togglePassword = (inputId, icon) => {
    const input = document.getElementById(inputId);
    if (input.type === "password") {
        input.type = "text";
        icon.classList.replace("fa-eye-slash", "fa-eye");
    } else {
        input.type = "password";
        icon.classList.replace("fa-eye", "fa-eye-slash");
    }
};

document.getElementById('registroForm').addEventListener('submit', async (e) => {
    e.preventDefault();

    const nombre = document.getElementById('nombre').value;
    const identificacion = document.getElementById('identificacion').value;
    const celular = document.getElementById('celular').value;
    const direccion = document.getElementById('direccion').value;
    const email = document.getElementById('email').value;
    const password = document.getElementById('password').value;
    const confirmPassword = document.getElementById('confirmPassword').value;

    if (password !== confirmPassword) {
        alert("⚠️ Las contraseñas no coinciden.");
        return;
    }
    if (password.length < 6) {
        alert("⚠️ La contraseña debe tener al menos 6 caracteres.");
        return;
    }

    try {
        const cred = await createUserWithEmailAndPassword(auth, email, password);

        await setDoc(doc(db, "usuarios", cred.user.uid), {
            nombre: nombre,
            email: email,
            telefono: celular,
            identificacion: identificacion,
            direccion: direccion,
            rol: "cliente",
            fecha_registro: new Date().toISOString()
        });

        alert("✅ ¡Registro exitoso! Ahora puedes iniciar sesión.");
        window.location.href = 'index.html';
    } catch (error) {
        console.error(error);
        if (error.code === 'auth/email-already-in-use') {
            alert('❌ El correo ya está registrado.');
        } else {
            alert(`❌ Error: ${error.message}`);
        }
    }
});