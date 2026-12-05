import { useState } from 'react'
import { Loader2 } from 'lucide-react'
import Modal from './Modal.jsx'
import Avatar from './Avatar.jsx'
import { useFriends } from '../lib/friends.jsx'

function today() {
  const d = new Date()
  const pad = (n) => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`
}

/**
 * "Who gave you this?" — pick one or more friends and/or type a name.
 * Calls onSubmit({ giverIds, otherName, date }) and closes when it resolves true.
 */
export default function GiftedForm({ item, onSubmit, onClose }) {
  const { friends = [] } = useFriends() ?? {}
  const [giverIds, setGiverIds] = useState([])
  const [otherName, setOtherName] = useState('')
  const [date, setDate] = useState(today())
  const [saving, setSaving] = useState(false)

  const sorted = [...friends].sort((a, b) => a.person.full_name.localeCompare(b.person.full_name))
  const canSave = (giverIds.length > 0 || otherName.trim()) && date && !saving

  function toggle(id) {
    setGiverIds((ids) => (ids.includes(id) ? ids.filter((x) => x !== id) : [...ids, id]))
  }

  async function handleSubmit(e) {
    e.preventDefault()
    setSaving(true)
    try {
      await onSubmit({ giverIds, otherName: otherName.trim(), date })
    } finally {
      setSaving(false)
    }
  }

  return (
    <Modal title="Who gave you this?" subtitle={`“${item.title}” will move to Gifts I received.`} onClose={onClose}>
      <form className="form" onSubmit={handleSubmit}>
        <fieldset className="field">
          <legend className="field__label">
            Friends <em>pick one or more</em>
          </legend>
          {sorted.length === 0 ? (
            <p className="field__hint">You have no friends on WishyStar yet. Type a name below instead.</p>
          ) : (
            <div className="giver-picks">
              {sorted.map(({ person }) => (
                <label key={person.id} className={`giver-pick ${giverIds.includes(person.id) ? 'giver-pick--on' : ''}`}>
                  <input
                    type="checkbox"
                    checked={giverIds.includes(person.id)}
                    onChange={() => toggle(person.id)}
                  />
                  <Avatar person={person} size={28} />
                  <span>{person.full_name}</span>
                </label>
              ))}
            </div>
          )}
        </fieldset>

        <label className="field">
          <span className="field__label">
            Someone else <em>optional</em>
          </span>
          <input
            className="input"
            value={otherName}
            onChange={(e) => setOtherName(e.target.value)}
            placeholder="e.g. Mum, Grandpa, my colleagues"
            maxLength={100}
          />
        </label>

        <label className="field">
          <span className="field__label">When</span>
          <input
            className="input"
            type="date"
            value={date}
            max={today()}
            onChange={(e) => setDate(e.target.value)}
            required
          />
        </label>

        <div className="form__actions">
          <button type="button" className="btn btn--ghost" onClick={onClose}>
            Cancel
          </button>
          <button type="submit" className="btn btn--primary" disabled={!canSave}>
            {saving && <Loader2 className="spin" size={16} />}
            Mark as gifted
          </button>
        </div>
      </form>
    </Modal>
  )
}
