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
    const { getAuth, GoogleAuthProvider, signInWithPopup, signInWithRedirect, getRedirectResult, signOut, onAuthStateChanged } = authMod;
    const { getFirestore, doc, setDoc, deleteDoc, getDocs, collection } = storeMod;

    const app = initializeApp(firebaseConfig);
    const auth = getAuth(app);
    const db = getFirestore(app);
    const provider = new GoogleAuthProvider();

    let user = null;
    const listeners = [];
    const notify = (err) => { for (const cb of listeners) cb(user, err || null); };

    // Falls eine Weiterleitung im Gang war (Rückfallweg, siehe signIn()), deren
    // Ergebnis bzw. einen möglichen Fehler einmalig einfangen.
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
        // Pop-up zuerst: bleibt im selben Tab/Kontext, daher kein Risiko, dass Safaris
        // Tracking-Schutz den Anmeldezustand bei einer Seiten-Weiterleitung verwirft
        // (das führte zu einer Endlos-Schleife aus Anmeldeversuchen).
        try { await signInWithPopup(auth, provider); return; }
        catch (e) {
          // Nur bei blockiertem/unmöglichem Pop-up auf Weiterleitung ausweichen,
          // nicht bei einem vom Nutzer geschlossenen Pop-up oder echten Fehlern.
          if (e?.code === 'auth/popup-blocked' || e?.code === 'auth/operation-not-supported-in-this-environment') {
            try { await signInWithRedirect(auth, provider); return; }
            catch (e2) { notify(e2); throw e2; }
          }
          notify(e); throw e;
        }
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
