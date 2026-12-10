import { render, screen, fireEvent } from '@testing-library/react';
import { describe, it, expect, vi, beforeEach } from 'vitest';
import { Sidebar } from '../components/Sidebar';
import { Post, User } from '../types';

describe('Sidebar', () => {
  const mockUser: User = {
    googleId: 'u1',
    role: 'user',
    fromName: 'Test User',
    gmail: 'test@example.com',
    registrationDate: new Date().toISOString(),
  };

  const mockPosts: Post[] = [
    {
      postId: 101,
      title: '検索で見つかる投稿',
      text: '美味しいランチでした',
      genreId: 1,
      genreName: 'グルメ',
      genreColor: '#ff0000',
      postDate: new Date().toISOString(),
      numReaction: 10,
      numView: 50,
      userId: 'user-a',
      placeId: 1,
    },
  ];

  const mockOnFilterChange = vi.fn();
  const mockOnPinClick = vi.fn();

  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('キーワードに一致する投稿だけを表示し、地図の絞り込みにも反映する', () => {
    const unrelated = {
      ...mockPosts[0],
      postId: 102,
      title: '公園',
      text: '散歩',
      genreName: '風景',
    };
    render(
      <Sidebar
        user={mockUser}
        posts={[...mockPosts, unrelated]}
        onFilterChange={mockOnFilterChange}
        onPinClick={mockOnPinClick}
      />
    );

    fireEvent.change(screen.getByPlaceholderText('キーワードで検索...'), {
      target: { value: 'ランチ' },
    });

    expect(screen.getByText('検索で見つかる投稿')).toBeInTheDocument();
    expect(screen.queryByText('公園')).not.toBeInTheDocument();
    expect(mockOnFilterChange).toHaveBeenLastCalledWith(mockPosts);
  });

  it('一致する投稿がなければ空の結果を表示する', () => {
    render(
      <Sidebar
        user={mockUser}
        posts={mockPosts}
        onFilterChange={mockOnFilterChange}
        onPinClick={mockOnPinClick}
      />
    );

    fireEvent.change(screen.getByPlaceholderText('キーワードで検索...'), {
      target: { value: '該当なし' },
    });

    expect(screen.getByText('該当する投稿が見つかりませんでした')).toBeInTheDocument();
    expect(mockOnFilterChange).toHaveBeenLastCalledWith([]);
  });
});
