Rails.application.routes.draw do
  # 업로드
  resources :uploads, only: [:new, :create]

  # 다운로드
  get '/:download_id', to: 'downloads#show', as: :download
  get '/:download_id/download', to: 'downloads#download', as: :download_file

  # 루트 경로
  root "uploads#new"

  # 헬스체크
  get "up" => "rails/health#show", as: :rails_health_check
end
