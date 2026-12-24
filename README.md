# MenuX — Digital Menu Platform

MenuX is an early-stage project exploring digital menus and QR-based catalogues for local businesses.

## First working model: P'S Delicacies

A restaurant menu concept for a local business in Bardoli, Gujarat.

- **Live demo:** https://golden-caramel-8c1468.netlify.app/
- **Model:** QR landing screen + mobile-friendly restaurant menu
- **Current features:** QR entry screen, menu categories, dish listing, phone-call link, and a basic owner mode to add/remove dishes and download an updated HTML page.
- **Project status:** Prototype / design concept. Restaurant details and menu items must be verified with the business before public use.

## Roadmap

1. Replace static menu data with Firebase Firestore.
2. Add secure owner authentication and role-based access.
3. Add live menu editing and item availability controls.
4. Add optional ordering and order-management features after validating demand.

## Technology

- HTML, CSS and JavaScript (current prototype)
- Netlify (demo hosting)
- Firebase Firestore / Authentication (planned)

## Important limitations

The current P'S Delicacies prototype is not yet connected to a cloud database. Its owner controls are not secure and changes do not automatically sync to all customers. Do not use it to collect real customer orders or payments yet.

---

Built as the first MenuX working model.
