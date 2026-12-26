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
    const { getAuth, GoogleAuthProvider, signInWithRedirect, getRedirectResult, signOut, onAuthStateChanged } = authMod;
    const { getFirestore, doc, setDoc, deleteDoc, getDocs, collection } = storeMod;

    const app = initializeApp(firebaseConfig);
    const auth = getAuth(app);
    const db = getFirestore(app);
    const provider = new GoogleAuthProvider();

    let user = null;
    const listeners = [];
    const notify = (err) => { for (const cb of listeners) cb(user, err || null); };

    // Weiterleitung statt Pop-up: zuverlässiger in Safari (Pop-ups werden dort oft
    // blockiert oder vom Tracking-Schutz abgebrochen). Nach der Rückkehr von Google
    // einen möglichen Fehler einmalig einfangen (z. B. nicht erlaubte Domain).
    getRedirectResult(auth).catch((e) => notify(e));

    onAuthStateChanged(auth, (u) => {
      user = u ? { uid: u.uid, email: u.email, displayName: u.displayName } : null;
      notify();
    });

    const col = () => collection(db, 'users', user.uid, 'records');

    resolve({
      /// cb(user|null, error|null) wird bei jeder Anmeldeänderung aufgerufen, auch beim ersten Laden.
      subscribe(cb) { listeners.push(cb); },
      async signIn() {
        try { await signInWithRedirect(auth, provider); }
        catch (e) { notify(e); throw e; }
      },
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
