import { Routes, Route } from 'react-router-dom'
import { Layout } from './components/layout/Layout'
import { Home } from './pages/Home'
import { DAOPage } from './pages/DAOPage'
import { Governance } from './pages/Governance'
import { Tasks } from './pages/Tasks'
import { NotFound } from './pages/NotFound'

function App() {
  return (
    <Routes>
      <Route element={<Layout />}>
        <Route path="/" element={<Home />} />
        <Route path="/dao/:address" element={<DAOPage />} />
        <Route path="/dao/:address/governance" element={<Governance />} />
        <Route path="/dao/:address/tasks" element={<Tasks />} />
        <Route path="*" element={<NotFound />} />
      </Route>
    </Routes>
  )
}

export default App
