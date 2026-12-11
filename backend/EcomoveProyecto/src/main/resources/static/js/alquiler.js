import { auth, db } from './api.js';
import { onAuthStateChanged } from 'https://www.gstatic.com/firebasejs/10.12.0/firebase-auth.js';
import { doc, getDoc, collection, addDoc } from 'https://www.gstatic.com/firebasejs/10.12.0/firebase-firestore.js';

const urlParams = new URLSearchParams(window.location.search);
const vehiculoId = urlParams.get('id');

let tiempoMinutos = 30;
let precioMinuto = 0;

document.getElementById('fecha-texto').textContent = new Date().toLocaleDateString('es-CO', { day: 'numeric', month: 'short', year: 'numeric' });

onAuthStateChanged(auth, async (user) => {
    if (!user) {
        window.location.href = 'index.html';
        return;
    }
    await cargarVehiculo();
});

async function cargarVehiculo() {
    try {
        const snap = await getDoc(doc(db, 'vehiculos_empresa', vehiculoId));
        if (!snap.exists()) throw new Error('Vehículo no encontrado');
        const v = snap.data();

        precioMinuto = v.precio_minuto || 500;
        document.getElementById('nombre-vehiculo').textContent = v.nombre;
        document.getElementById('precio-vehiculo').textContent = `$${precioMinuto} COP / min`;
        document.getElementById('codigo-qr').textContent = vehiculoId;
        actualizarCosto();
    } catch (error) {
        console.error(error);
        document.getElementById('precio-vehiculo').textContent = 'No disponible';
    }
}

window.cambiarTiempo = (delta) => {
    tiempoMinutos = Math.max(15, Math.min(120, tiempoMinutos + delta));
    document.getElementById('tiempo-seleccionado').innerText = tiempoMinutos;
    document.getElementById('tiempo-texto').innerText = `${tiempoMinutos} min`;
    actualizarCosto();
};

function actualizarCosto() {
    const costo = tiempoMinutos * precioMinuto;
    document.getElementById('costo-total').innerText = `$${costo.toLocaleString('es-CO')} COP`;
}

window.mostrarModal = async () => {
    try {
        const sesion = JSON.parse(localStorage.getItem('usuarioLogueado') || '{}');
        const ahora = new Date();
        const costo = tiempoMinutos * precioMinuto;

        const reserva = {
            usuario_id: auth.currentUser.uid,
            vehiculo_id: vehiculoId,
            tiempo_minutos: tiempoMinutos,
            costo_total: costo,
            estado: 'pendiente_desbloqueo',
            fecha_hora_inicio: ahora.toISOString(),
            fecha_creacion: ahora.toISOString(),
            codigo_qr: 'WEB-' + Math.random().toString(36).substr(2, 8).toUpperCase(),
            usuario_nombre: sesion.nombre || ''
        };

        await addDoc(collection(db, 'reservas'), reserva);
        document.getElementById('modal-qr').style.display = 'flex';
    } catch (error) {
        alert('Error al crear reserva: ' + error.message);
    }
};