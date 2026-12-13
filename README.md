# 🚨 SOSync – Smart Emergency Response & Coordination System

SOSync is a web-based Smart Emergency Response & Coordination System designed to improve the coordination of emergency incidents, response units, and hospitals.

Developed as an academic project, SOSync provides a centralized platform where emergency incidents can be reported, prioritized, and coordinated through an interactive command center. It also includes intelligent hospital recommendations, emergency resource visualization, route monitoring, and response analytics.

The project focuses on making emergency information easier to access, understand, and coordinate through a modern and responsive web application.

---

## 🎯 Project Objectives

- Provide a centralized platform for emergency reporting and coordination.
- Organize incidents according to their urgency and priority.
- Support the coordination of ambulances, police units, and fire services.
- Recommend suitable hospitals based on emergency requirements.
- Visualize emergency incidents and response resources on an interactive map.
- Maintain emergency records and response history.
- Demonstrate how web technologies and database systems can support emergency coordination.

### Core Workflow

**Report → Prioritize → Coordinate → Recommend → Route → Monitor → Resolve → Analyze**

---

## ✨ Key Features

### 🚨 Emergency Management
- Emergency incident reporting.
- Structured collection of reporter and incident information.
- Emergency priority classification.
- Emergency status monitoring.
- Incident history and timeline.

### 🚑 Emergency Resource Coordination
- Ambulance coordination.
- Police unit coordination.
- Fire and rescue service coordination.
- Resource availability visualization.
- Response-unit recommendation.

### 🏥 Intelligent Hospital Recommendation
- Hospital recommendations based on emergency requirements.
- Medical facility and specialty matching.
- Hospital availability information.
- Distance and estimated travel time considerations.
- Hospital suitability scoring.
- Hospital image integration using Supabase Storage.

### 🗺️ Interactive Command Center
- Interactive Chandigarh map.
- Emergency incident markers.
- Hospital and response-resource visualization.
- Route visualization.
- Simulated movement and ETA updates.

### 📊 Monitoring and Analytics
- Emergency dashboard.
- Emergency response history.
- Status tracking.
- Notifications.
- Search and filtering.
- Response analytics.

### 🔐 Authentication and Access Control
- Citizen registration and login.
- Officer registration and login.
- Officer application approval workflow.
- Administrator access.
- Role-based access and protected routes.

---

## 🏥 Intelligent Hospital Recommendation

One of the main features of SOSync is its intelligent hospital recommendation system.

Instead of selecting a hospital based only on geographical distance, the system considers multiple factors:

- Emergency category.
- Required medical facilities.
- Hospital availability.
- Distance.
- Estimated travel time.
- Hospital suitability.

The objective is to recommend a hospital that is appropriate for the reported emergency rather than simply choosing the nearest facility.

> **Important:** Hospital recommendations are decision-support suggestions based on available project data. They are not medical diagnoses or replacements for professional medical decisions.

---

## 🗺️ Interactive Emergency Map

SOSync uses **Leaflet.js** and **OpenStreetMap** to provide an interactive map-based view of emergency coordination.

The map can display:

- Emergency incidents.
- Ambulances.
- Hospitals.
- Police units.
- Fire stations.
- Emergency response routes.

The prototype also demonstrates simulated vehicle movement, ETA updates, and emergency status changes.

---

## 🔐 Authentication and Database Integration

SOSync uses **Supabase** for backend services and database integration.

### Supabase Features

- **Supabase Authentication:** Handles user registration and login.
- **PostgreSQL:** Stores structured application data.
- **Row Level Security (RLS):** Provides database-level access control.
- **Supabase Storage:** Stores and serves hospital images.
- **Role and approval management:** Supports different access levels and officer application approval.

### Database Entities

The database is designed to support SOSync's main entities, including:

- Users
- Officers
- Emergency Requests
- Medical Facilities
- Ambulances
- Hospital Availability
- Responses
- Routes
- Locations

Database schema, security policies, seed data, and storage configuration are maintained in the `supabase/sosync/` directory.

---

## 🛠️ Technology Stack

### Frontend
- React.js
- JavaScript (ES6+)
- HTML5
- CSS3
- React Router
- Vite

### Mapping
- Leaflet.js
- OpenStreetMap

### Backend and Database
- Supabase
- PostgreSQL
- Supabase Authentication
- Supabase Storage
- Row Level Security (RLS)

### Development and Deployment
- Visual Studio Code
- Git
- GitHub
- Vercel
- npm

---

## ⚛️ React Concepts Demonstrated

The project demonstrates practical use of React concepts, including:

- Components and JSX.
- Props and state management.
- React Hooks.
- `useState`
- `useEffect`
- `useRef`
- `useMemo`
- `useCallback`
- Conditional rendering.
- List rendering.
- Reusable components.
- Custom hooks.
- React Router.
- Dynamic routes.
- Protected routes.
- Context-based state management.

---

## 📂 Project Structure

```text
SOSync/
│
├── public/
│   └── hospital-illustrations/
│
├── src/
│   ├── assets/
│   ├── components/
│   ├── contexts/
│   ├── data/
│   ├── hooks/
│   ├── pages/
│   ├── utils/
│   ├── App.jsx
│   └── main.jsx
│
├── supabase/
│   └── sosync/
│       ├── 01_sosync_schema.sql
│       ├── 02_sosync_rls_policies.sql
│       ├── 03_sosync_seed_data.sql
│       └── 04_sosync_storage.sql
│
├── .gitignore
├── index.html
├── package.json
├── package-lock.json
├── vite.config.js
├── vercel.json
└── README.md
```

*Note: This structure highlights the main project directories. Individual files and folders may vary as the project evolves.*

---

## 🚀 Deployment

SOSync is deployed using **Vercel**, with GitHub used for source-code management.

**Live Project:** https://so-sync.vercel.app

---

## ⚠️ Project Scope and Limitations

SOSync is an academic emergency-response coordination project.

- Emergency movement and telemetry may be simulated rather than obtained from real vehicles.
- Hospital availability depends on the data available in the project database.
- Route visualization does not imply integration with official emergency dispatch services.
- SOSync is not a replacement for India's ERSS-112 emergency service.
- Hospital recommendations are decision-support suggestions, not medical diagnoses.
- Actual emergency dispatch, verified live hospital capacity, and real-time GPS require integration with authorized external services.

---

## 🔮 Future Enhancements

Potential future improvements include:

- Real-time GPS tracking of emergency vehicles.
- Integration with authorized emergency-service APIs.
- Verified live hospital availability and bed-capacity feeds.
- Real-time notifications and event updates.
- Advanced emergency analytics and heatmaps.
- Improved resource allocation algorithms.
- Audit logging and enhanced security.
- Mobile application support.

---

## 🎓 Academic Project

**Project Name:** SOSync – Smart Emergency Response & Coordination System

**Domain:** Web Development and Emergency Response Coordination

**Primary Focus:** React, JavaScript, HTML5, CSS3, Database Integration, and Interactive Mapping.

**Deployment Platform:** Vercel

---

## 👥 Contribution

Contributions, suggestions, and improvements are welcome.

For project-related suggestions or issues, please use the GitHub repository's Issues section.

---

<p align="center">

**SOSync – Connecting emergency information, resources, and hospitals for smarter response coordination.** 🚨

</p>