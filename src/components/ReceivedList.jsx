import { useState } from 'react'
import { Link } from 'react-router-dom'
import { ExternalLink, Gift } from 'lucide-react'
import Avatar from './Avatar.jsx'
import { formatPrice, hostname } from '../lib/format.js'
import { isUploadedPhoto } from '../lib/photos.js'

/** "Harry, Isabella & Mum" */
export function giversLabel(gift) {
  const names = [...gift.givers.map((g) => g.full_name), gift.gifted_other].filter(Boolean)
  if (names.length <= 1) return names[0] ?? ''
  return `${names.slice(0, -1).join(', ')} & ${names.at(-1)}`
}

function formatGiftDate(date) {
  const [y, m, d] = date.split('-').map(Number)
  return new Date(y, m - 1, d).toLocaleDateString(undefined, { day: 'numeric', month: 'short', year: 'numeric' })
}

function Thumb({ url }) {
  const [broken, setBroken] = useState(false)
  if (!url || broken) return <Gift size={22} strokeWidth={1.5} />
  return (
    <img
      src={url}
      alt=""
      loading="lazy"
      className={isUploadedPhoto(url) ? 'received__photo' : undefined}
      onError={() => setBroken(true)}
    />
  )
}

/**
 * Gifts someone received. `myId` links givers who are you/your friends;
 * `onUndo` (own list only) puts a gift back on the wishlist.
 */
export default function ReceivedList({ gifts, onUndo }) {
  return (
    <ul className="received">
      {gifts.map((gift) => (
        <li key={gift.id} className="received__row">
          <div className="received__thumb">
            <Thumb url={gift.image_url} />
          </div>
          <div className="received__body">
            <h3 className="received__title">{gift.title}</h3>
            <p className="received__from">
              <span className="received__avatars">
                {gift.givers.slice(0, 4).map((g) => (
                  <Link key={g.id} to={`/app/friends/${g.id}`} title={g.full_name}>
                    <Avatar person={g} size={22} />
                  </Link>
                ))}
              </span>
              From {giversLabel(gift)}
            </p>
            <p className="received__meta">
              {formatGiftDate(gift.gifted_at)}
              {formatPrice(gift.price, gift.currency) && (
                <>
                  <span className="dot">·</span>
                  {formatPrice(gift.price, gift.currency)}
                </>
              )}
              {gift.url && (
                <>
                  <span className="dot">·</span>
                  <a href={gift.url} target="_blank" rel="noreferrer noopener">
                    {hostname(gift.url) ?? 'Link'} <ExternalLink size={12} />
                  </a>
                </>
              )}
            </p>
          </div>
          {onUndo && (
            <button
              className="btn btn--link btn--sm"
              onClick={() => onUndo(gift)}
              title="Put it back on my wishlist"
            >
              Undo
            </button>
          )}
        </li>
      ))}
    </ul>
  )
}
