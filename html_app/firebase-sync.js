// Google-Login + Cloud-Statistiken via Firebase, für den Einsatz außerhalb von claude.ai
// (z. B. GitHub Pages). Ohne eingetragene Projektdaten in firebase-config.js bleibt
// window.FirebaseSync null, und die App läuft rein lokal weiter.
import { firebaseConfig } from './firebase-config.js';

function resolve(value) {
  window.FirebaseSync = value;
  window.__fsResolve?.(value);
}

if (!firebaseConfig) {
  resolve(null);
} else {
  try {
    const SDK = '11.0.2';
    const [{ initializeApp }, authMod, storeMod] = await Promise.all([
      import(`https://www.gstatic.com/firebasejs/${SDK}/firebase-app.js`),
      import(`https://www.gstatic.com/firebasejs/${SDK}/firebase-auth.js`),
      import(`https://www.gstatic.com/firebasejs/${SDK}/firebase-firestore.js`),
    ]);
    const { getAuth, GoogleAuthProvider, signInWithPopup, signOut, onAuthStateChanged } = authMod;
    const { getFirestore, doc, setDoc, deleteDoc, getDocs, collection } = storeMod;

    const app = initializeApp(firebaseConfig);
    const auth = getAuth(app);
    const db = getFirestore(app);
    const provider = new GoogleAuthProvider();

    let user = null;
    const listeners = [];
    onAuthStateChanged(auth, (u) => {
      user = u ? { uid: u.uid, email: u.email, displayName: u.displayName } : null;
      for (const cb of listeners) cb(user);
    });

    const col = () => collection(db, 'users', user.uid, 'records');

    resolve({
      /// cb(user|null) wird bei jeder Anmeldeänderung aufgerufen, auch beim ersten Laden.
      subscribe(cb) { listeners.push(cb); },
      signIn: () => signInWithPopup(auth, provider),
      signOut: () => signOut(auth),
      async getRecords() {
        if (!user) return [];
        const snap = await getDocs(col());
        return snap.docs.map((d) => d.data());
      },
      async setRecord(r) {
        if (!user) return;
        await setDoc(doc(db, 'users', user.uid, 'records', r.id), r);
      },
      async deleteRecord(id) {
        if (!user) return;
        await deleteDoc(doc(db, 'users', user.uid, 'records', id));
      },
    });
  } catch (e) {
    console.warn('Firebase-Einrichtung fehlgeschlagen', e);
    resolve(null);
  }
}
